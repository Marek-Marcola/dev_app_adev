export PATH=/usr/local/bin/alias-adev:$HOME/.alias-adev:$PATH

a() {
  local desc="@@application development (via adev.sh)@@"
  adev.sh "$@"
}

cda() {
  local desc="@@change working directory to adev $EDIR@@"
  local D="/usr/local/etc/adev.d"
  cd $D
  pwd
}
