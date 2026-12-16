#!/usr/bin/env bash
set -euo pipefail

# Restrict pushes to the matching Docker Hub repository even if metadata changes.
case "$IMAGE" in
  ghcr.io/ohmyzsh/zsh|ghcr.io/ohmyzsh/ohmyzsh) ;;
  *) echo "Unexpected source image: $IMAGE" >&2; exit 1 ;;
esac
if [[ ! $DIGEST =~ ^sha256:[0-9a-f]{64}$ ]]; then
  echo "Missing or invalid index digest for $IMAGE" >&2
  exit 1
fi

# Use the builder's exact tags, including any normalization of upstream release names.
tags="$(jq -er --arg image "$IMAGE:" --argjson count "$EXPECTED_TAGS" '
  .tags
  | if type == "array" and (unique | length) == $count and length == $count
       and all(.[]; startswith($image) and (ltrimstr($image) | test("^[A-Za-z0-9_][A-Za-z0-9_.-]{0,127}\\z")))
    then .[] | ltrimstr("ghcr.io/")
    else error("Missing or invalid tags for " + $image)
    end
' <<< "$METADATA")"
mapfile -t destinations <<< "$tags"

# A copy-only rerun can reuse a digest superseded by a newer publication.
if [[ ${GITHUB_RUN_ATTEMPT:?} != 1 ]]; then
  for tag in "${destinations[@]}"; do
    current="$(regctl manifest head "ghcr.io/$tag" --require-list)"
    if [[ $current != "$DIGEST" ]]; then
      echo "ghcr.io/$tag now points to $current instead of $DIGEST. Retry the latest publishing run." >&2
      exit 1
    fi
  done
fi

source_ref="$IMAGE@$DIGEST"
regctl image copy --referrers --digest-tags "$source_ref" "${destinations[0]}"

# Preserve the exact signed bytes, including any trailing newline.
if (( ${#destinations[@]} > 1 )); then
  index="$(mktemp)"
  trap 'rm -f "$index"' EXIT
  regctl manifest get "$source_ref" --format raw-body > "$index"
  echo "${DIGEST#sha256:}  $index" | sha256sum -c
  media_type="$(jq -er '.mediaType' "$index")"
  for alias in "${destinations[@]:1}"; do
    regctl manifest put "$alias" --content-type "$media_type" < "$index"
  done
fi
