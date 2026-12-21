#!/bin/sh
set -eu

player="$(dirname "$0")/frame-sequence-player"
tmp_dir="$(mktemp -d)"
trap 'rm -f "$tmp_dir/input.ppm" "$tmp_dir/output.fseq" "$tmp_dir/roundtrip.fseq"; rmdir "$tmp_dir"' EXIT

printf 'P3\n4 2\n255\n255 0 0 255 0 0 255 0 0 255 0 0\n255 0 0 255 0 0 255 0 0 255 0 0\n' > "$tmp_dir/input.ppm"

check_dimensions() {
  expected_width="$1"
  expected_height="$2"
  shift 2
  "$player" "$@" "$tmp_dir/input.ppm" "-O$tmp_dir/output.fseq"
  set -- $(od -An -j 8 -N 8 -tu4 "$tmp_dir/output.fseq")
  if [ "$#" -ne 2 ] || [ "$1" -ne "$expected_width" ] || [ "$2" -ne "$expected_height" ]; then
    echo "Expected ${expected_width}x${expected_height}, got $*" >&2
    exit 1
  fi
}

check_dimensions 32 32
check_dimensions 32 32 --led-daemon
check_dimensions 64 32 --led-cols=64 --led-rows=32
check_dimensions 128 128 --led-cols=128 --led-rows=64 --led-parallel=2
check_dimensions 32 64 --led-cols=64 --led-rows=32 --led-pixel-mapper=Rotate:90
check_dimensions 32 64 --led-cols=32 --led-rows=16 --led-chain=4 '--led-pixel-mapper=U-mapper;Rotate:90'
check_dimensions 32 64 --led-cols=64 --led-rows=32 --led-multiplexing=1 --led-pixel-mapper=Rotate:90

"$player" --led-cols=64 --led-rows=32 --led-multiplexing=1 --led-pixel-mapper=Rotate:90 \
  "$tmp_dir/output.fseq" "-O$tmp_dir/roundtrip.fseq"
cmp "$tmp_dir/output.fseq" "$tmp_dir/roundtrip.fseq"
if "$player" --led-cols=64 --led-rows=32 "$tmp_dir/output.fseq" "-O$tmp_dir/roundtrip.fseq"; then
  echo "Expected mismatched FSEQ dimensions to fail" >&2
  exit 1
fi
if "$player" --led-rows=7 "$tmp_dir/input.ppm" "-O$tmp_dir/roundtrip.fseq"; then
  echo "Expected invalid matrix options to fail" >&2
  exit 1
fi

echo "Frame sequence conversion tests passed."
