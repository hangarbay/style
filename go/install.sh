#!/bin/sh
# Template installer: downloads a prebuilt release from GitHub Releases and
# installs it on Linux or macOS. Copy this file to a project's repository root
# as install.sh, then adjust OWNER, REPO, and BINARY below to match the
# project's release artifacts.
set -eu
# Usage: ./install.sh [-b bindir] [-v tag] [-d]

OWNER="example"
REPO="myproject"
BINARY="myproject"

BINDIR="${BINDIR:-/usr/local/bin}"
CHECKSUMS_FILE="${CHECKSUMS_FILE:-checksums.txt}"
GITHUB_API="https://api.github.com/repos/${OWNER}/${REPO}/releases"
GITHUB_DOWNLOAD="https://github.com/${OWNER}/${REPO}/releases/download"

log() { printf 'install.sh: %s\n' "${1}" >&2; }
die() { log "error: ${1}"; exit 1; }

usage() {
  printf '%s\n\n' "install.sh: install ${BINARY} from https://github.com/${OWNER}/${REPO}/releases"
  printf '%s\n' "Usage: install.sh [-b bindir] [-v tag] [-d]"
  printf '%s\n' "  -b  install directory, default \$BINDIR or /usr/local/bin"
  printf '%s\n' "  -v  release tag to install, default \$VERSION or the latest release"
  printf '%s\n' "  -d  trace shell commands for debugging"
  exit 2
}

is_command() { command -v "${1}" >/dev/null 2>&1; }

http_download() { # url, destination file
  if is_command curl; then
    curl -fsSL -o "${2}" "${1}"
  elif is_command wget; then
    wget -q -O "${2}" "${1}"
  else
    die "curl or wget is required"
  fi
}

http_body() { # url, prints the response body
  if is_command curl; then
    curl -fsSL "${1}"
  elif is_command wget; then
    wget -qO- "${1}"
  else
    die "curl or wget is required"
  fi
}

sha256() { # file, prints its sha-256 sum
  sum=$(sha256sum "${1}" 2>/dev/null | cut -d ' ' -f 1)
  if [ -n "${sum}" ]; then
    printf '%s\n' "${sum}"; return 0
  fi
  sum=$(shasum -a 256 "${1}" 2>/dev/null | cut -d ' ' -f 1)
  if [ -n "${sum}" ]; then
    printf '%s\n' "${sum}"; return 0
  fi
  sum=$(openssl dgst -sha256 "${1}" 2>/dev/null | sed 's/^.*= *//')
  if [ -n "${sum}" ]; then
    printf '%s\n' "${sum}"; return 0
  fi
  die "need one of sha256sum, shasum, or openssl to verify checksums"
}

parse_args() {
  while getopts "b:dv:h" arg; do
    case "${arg}" in
      b) BINDIR="${OPTARG}" ;;
      d) set -x ;;
      v) VERSION="${OPTARG}" ;;
      h) usage ;;
      *) usage ;;
    esac
  done
  shift $((OPTIND - 1))
  if [ "$#" -gt 0 ]; then
    VERSION="${1}"
  fi
}

detect_platform() {
  os=$(uname -s | tr '[:upper:]' '[:lower:]')
  case "${os}" in
    darwin*) os=darwin ;;
    linux) ;;
    *) die "unsupported operating system: $(uname -s); this installer targets Linux and macOS" ;;
  esac
  arch=$(uname -m)
  case "${arch}" in
    x86_64 | amd64 | i86pc) arch=amd64 ;;
    i686 | i386 | x86) arch=386 ;;
    aarch64 | arm64) arch=arm64 ;;
    *) die "unsupported architecture: $(uname -m)" ;;
  esac
  OS="${OS:-${os}}"
  ARCH="${ARCH:-${arch}}"
  case "${OS}" in
    darwin | linux) ;;
    *) die "unsupported operating system: ${OS}" ;;
  esac
  case "${ARCH}" in
    amd64 | arm64 | 386) ;;
    *) die "unsupported architecture: ${ARCH}" ;;
  esac
}

resolve_version() {
  if [ -n "${VERSION:-}" ]; then
    return 0
  fi
  VERSION=$(http_body "${GITHUB_API}/latest" \
    | sed -n 's/.*"tag_name":[ ]*"\([^"]*\)".*/\1/p' \
    | head -n 1)
  if [ -z "${VERSION}" ]; then
    die "could not resolve the latest release from ${GITHUB_API}"
  fi
  case "${VERSION}" in
    v*) ;;
    *) VERSION="v${VERSION}" ;;
  esac
}

parse_args "$@"
WORK_DIR=$(mktemp -d "${TMPDIR:-/tmp}/${BINARY}-inst.XXXXXX")
trap 'rm -rf "${WORK_DIR}"' EXIT
detect_platform
resolve_version

log "installing ${BINARY} ${VERSION} for ${OS}/${ARCH}"

TARBALL="${BINARY}-${VERSION}-${OS}-${ARCH}.tar.gz"
download_url="${GITHUB_DOWNLOAD}/${VERSION}"
http_download "${download_url}/${TARBALL}" "${WORK_DIR}/${TARBALL}"
http_download "${download_url}/${CHECKSUMS_FILE}" "${WORK_DIR}/${CHECKSUMS_FILE}"

want=$(awk -v tarball="${TARBALL}" '$2 == tarball { print $1 }' "${WORK_DIR}/${CHECKSUMS_FILE}")
if [ -z "${want}" ]; then
  die "${CHECKSUMS_FILE} has no checksum for ${TARBALL}"
fi
got=$(sha256 "${WORK_DIR}/${TARBALL}")
if [ "${want}" != "${got}" ]; then
  die "checksum mismatch for ${TARBALL}: expected ${want}, got ${got}"
fi

(cd "${WORK_DIR}" && tar --no-same-owner -xzf "${TARBALL}") || die "could not extract ${TARBALL}"
bin_path=$(find "${WORK_DIR}" -type f -name "${BINARY}" | head -n 1)
if [ -z "${bin_path}" ]; then
  die "${TARBALL} does not contain a ${BINARY} executable"
fi

if [ -d "${BINDIR}" ]; then
  target_dir="${BINDIR}"
else
  target_dir=$(dirname "${BINDIR}")
fi
if [ "$(id -u)" -ne 0 ] && [ ! -w "${target_dir}" ]; then
  is_command sudo || die "${BINDIR} is not writable; rerun as root or with -b <writable directory>"
  sudo mkdir -p "${BINDIR}"
  sudo install -m 0755 "${bin_path}" "${BINDIR}/"
else
  mkdir -p "${BINDIR}"
  install -m 0755 "${bin_path}" "${BINDIR}/"
fi

log "installed ${BINDIR}/${BINARY} (${VERSION})"
if ! "${BINDIR}/${BINARY}" --version; then
  log "warning: ${BINDIR}/${BINARY} --version failed; verify the installation"
fi
case ":${PATH}:" in
  *":${BINDIR}:"*) ;;
  *) log "note: ${BINDIR} is not on PATH" ;;
esac
