#!/bin/bash
#
# ios-doctor.sh — report whether this Mac is ready for iOS development.
# Read-only: it installs nothing, changes no setting, and never uses sudo.
# Used by `/factory provision-ios` (RFC-0008).
#
# Usage: ios-doctor.sh [--min NAME=VERSION]... [--min-disk-gb N]
#                      [--backend] [--project-dir DIR]
#
#   --min NAME=VERSION  minimum version for macos, xcode, git, gh, brew,
#                       supabase, or deno. Repeatable.
#   --min-disk-gb N     minimum free disk space in GB.
#   --backend           also check the Supabase tools. This is automatic when
#                       the project directory contains supabase/.
#   --project-dir DIR   project directory. Default: the current directory.
#
# Output: one line for each item, after a header line:
#   ITEM|STATUS|LEVEL|DETAIL
#   STATUS  OK | MISSING | OUTDATED | NOT VERIFIED
#   LEVEL   required | release | recommended | optional | backend
#
# macos, xcode, and disk_space are NOT VERIFIED when no minimum is given,
# because presence alone does not show that they are new or large enough.
# Signing identities are counted only. Names are never printed.
#
# Exit: 0 when the report is complete, 2 for bad usage or a computer that is
# not a Mac.
#
# IOS_DOCTOR_APPS_DIR overrides /Applications (for tests).

set -euo pipefail

APPS_DIR="${IOS_DOCTOR_APPS_DIR:-/Applications}"
PROJECT_DIR="."
BACKEND=0
MINS=" "
MIN_DISK=""

usage() { sed -n '2,29p' "$0" | sed 's/^# \{0,1\}//'; }
die() { echo "ios-doctor: $1" >&2; exit 2; }

while [ $# -gt 0 ]; do
    case "$1" in
        --min)
            [[ "${2:-}" =~ ^(macos|xcode|git|gh|brew|supabase|deno)=[0-9]+(\.[0-9]+)*$ ]] \
                || die "--min needs NAME=VERSION, got '${2:-}'"
            MINS="$MINS$2 "; shift 2 ;;
        --min-disk-gb)
            [[ "${2:-}" =~ ^[0-9]+$ ]] || die "--min-disk-gb needs a whole number"
            MIN_DISK="$2"; shift 2 ;;
        --backend) BACKEND=1; shift ;;
        --project-dir)
            [ -d "${2:-}" ] || die "--project-dir needs an existing directory"
            PROJECT_DIR="$2"; shift 2 ;;
        -h|--help) usage; exit 0 ;;
        *) die "unknown option '$1' (try --help)" ;;
    esac
done

[ "$(uname -s)" = "Darwin" ] || die "this computer is not a Mac"

row() { printf '%s|%s|%s|%s\n' "$1" "$2" "$3" "$4"; }

min_for() {
    local pair
    for pair in $MINS; do
        if [ "${pair%%=*}" = "$1" ]; then echo "${pair#*=}"; fi
    done | tail -1
}

# ver_ge A B — true when version A is equal to or newer than version B.
ver_ge() {
    awk -v a="$1" -v b="$2" 'BEGIN {
        n = split(a, x, "."); m = split(b, y, ".")
        for (i = 1; i <= (n > m ? n : m); i++) {
            if (x[i] + 0 > y[i] + 0) exit 0
            if (x[i] + 0 < y[i] + 0) exit 1
        }
        exit 0
    }'
}

# versioned ITEM LEVEL VERSION STATUS_WITHOUT_MINIMUM [NOTE]
versioned() {
    local item="$1" level="$2" version="$3" fallback="$4" note="${5:-}" min
    min=$(min_for "$item")
    if [ -z "$version" ]; then
        row "$item" "NOT VERIFIED" "$level" "version could not be read$note"
    elif [ -z "$min" ]; then
        if [ "$fallback" = "OK" ]; then
            row "$item" "OK" "$level" "$version$note"
        else
            row "$item" "NOT VERIFIED" "$level" "$version, no minimum given$note"
        fi
    elif ver_ge "$version" "$min"; then
        row "$item" "OK" "$level" "$version, minimum $min$note"
    else
        row "$item" "OUTDATED" "$level" "$version, minimum $min$note"
    fi
}

first_version() { grep -Eo '[0-9]+(\.[0-9]+)+' | head -1 || true; }

# tool ITEM LEVEL — presence and version of a command-line tool.
tool() {
    if ! command -v "$1" >/dev/null 2>&1; then
        row "$1" "MISSING" "$2" "not found on PATH"
        return
    fi
    versioned "$1" "$2" "$("$1" --version 2>/dev/null </dev/null | first_version)" OK
}

# present ITEM LEVEL — presence only. The tool is not started.
present() {
    if command -v "$1" >/dev/null 2>&1; then
        row "$1" "OK" "$2" "found, version not checked"
    else
        row "$1" "MISSING" "$2" "not found on PATH"
    fi
}

echo "ITEM|STATUS|LEVEL|DETAIL"

# --- Mac -------------------------------------------------------------------
versioned macos required "$(sw_vers -productVersion 2>/dev/null || true)" "NOT VERIFIED"

if [ "$(sysctl -n hw.optional.arm64 2>/dev/null || echo 0)" = "1" ]; then
    row processor "OK" required "Apple silicon"
else
    row processor "OK" required "$(uname -m)"
fi

FREE_GB=$(df -Pk "$HOME" 2>/dev/null | awk 'NR==2 {printf "%d", $4 / 1048576}' || true)
if [ -z "$FREE_GB" ]; then
    row disk_space "NOT VERIFIED" required "free space could not be read"
elif [ -z "$MIN_DISK" ]; then
    row disk_space "NOT VERIFIED" required "$FREE_GB GB free, no minimum given"
elif [ "$FREE_GB" -ge "$MIN_DISK" ]; then
    row disk_space "OK" required "$FREE_GB GB free, minimum $MIN_DISK"
else
    row disk_space "OUTDATED" required "$FREE_GB GB free, minimum $MIN_DISK"
fi

# --- Xcode -----------------------------------------------------------------
SELECTED=$(xcode-select -p 2>/dev/null || true)

app_version() {
    plutil -extract CFBundleShortVersionString raw -o - "$1/Contents/version.plist" 2>/dev/null || true
}

# Use the selected Xcode. Otherwise use the newest one in the apps directory.
XCODE_APP=""
XCODE_VERSION=""
XCODE_COUNT=0
for app in "$APPS_DIR"/Xcode*.app; do
    [ -d "$app/Contents/Developer" ] || continue
    XCODE_COUNT=$((XCODE_COUNT + 1))
    v=$(app_version "$app")
    if [ -z "$XCODE_APP" ] || ver_ge "${v:-0}" "${XCODE_VERSION:-0}"; then
        XCODE_APP="$app"; XCODE_VERSION="$v"
    fi
done
case "$SELECTED" in
    *.app/Contents/Developer)
        if [ -d "$SELECTED" ]; then
            XCODE_APP="${SELECTED%/Contents/Developer}"
            XCODE_VERSION=$(app_version "$XCODE_APP")
            [ "$XCODE_COUNT" -gt 0 ] || XCODE_COUNT=1
        fi ;;
esac

if [ -z "$XCODE_APP" ]; then
    row xcode "MISSING" required "no Xcode application found"
    row developer_dir "NOT VERIFIED" required "needs Xcode, selected: ${SELECTED:-none}"
    row license_first_launch "NOT VERIFIED" required "needs Xcode"
    row simulator_runtime "NOT VERIFIED" required "needs Xcode"
    row iphone_simulator "NOT VERIFIED" required "needs Xcode"
else
    versioned xcode required "$XCODE_VERSION" "NOT VERIFIED" ", $XCODE_COUNT installed"

    if [ "$SELECTED" = "$XCODE_APP/Contents/Developer" ]; then
        row developer_dir "OK" required "$SELECTED"
    else
        row developer_dir "MISSING" required "selected: ${SELECTED:-none}, expected: $XCODE_APP/Contents/Developer"
    fi

    # DEVELOPER_DIR targets this Xcode without changing the selection.
    export DEVELOPER_DIR="$XCODE_APP/Contents/Developer"

    rc=0
    launch=$(xcodebuild -checkFirstLaunchStatus 2>&1 </dev/null) || rc=$?
    sdk_rc=0
    sdk=$(xcrun --sdk iphonesimulator --show-sdk-version 2>&1 </dev/null) || sdk_rc=$?
    if printf '%s\n%s\n' "$launch" "$sdk" | grep -qi 'license'; then
        row license_first_launch "MISSING" required "license not accepted"
    elif [ "$rc" -ne 0 ]; then
        row license_first_launch "MISSING" required "first launch setup not complete"
    elif [ "$sdk_rc" -ne 0 ]; then
        row license_first_launch "NOT VERIFIED" required "simulator SDK could not be read"
    else
        row license_first_launch "OK" required "first launch complete"
    fi

    if runtimes=$(xcrun simctl list runtimes 2>/dev/null </dev/null); then
        found=$(printf '%s\n' "$runtimes" | grep -E '^iOS ' | grep -vi 'unavailable' | awk '{print $2}' | tr '\n' ' ' || true)
        if [ -n "$found" ]; then
            row simulator_runtime "OK" required "iOS ${found% }"
        else
            row simulator_runtime "MISSING" required "no usable iOS runtime"
        fi
    else
        row simulator_runtime "NOT VERIFIED" required "simctl did not run"
    fi

    if devices=$(xcrun simctl list devices available 2>/dev/null </dev/null); then
        count=$(printf '%s\n' "$devices" | grep -c 'iPhone' || true)
        if [ "$count" -gt 0 ]; then
            row iphone_simulator "OK" required "$count available"
        else
            row iphone_simulator "MISSING" required "no iPhone simulator"
        fi
    else
        row iphone_simulator "NOT VERIFIED" required "simctl did not run"
    fi
    unset DEVELOPER_DIR
fi

# --- Git -------------------------------------------------------------------
# /usr/bin/git is a placeholder that opens an install dialog when no developer
# tools exist. Do not start it in that case.
if [ -z "$SELECTED" ] && [ "$(command -v git || true)" = "/usr/bin/git" ]; then
    row git "MISSING" required "developer tools not installed"
else
    tool git required
fi

# --- Release ---------------------------------------------------------------
if identities=$(security find-identity -v -p codesigning 2>/dev/null); then
    n=$(printf '%s\n' "$identities" | awk '/valid identities found/ {print $1}' | tail -1)
    if [ -z "$n" ]; then
        row signing_identity "NOT VERIFIED" release "count could not be read"
    elif [ "$n" -gt 0 ]; then
        row signing_identity "OK" release "$n found"
    else
        row signing_identity "MISSING" release "0 found"
    fi
else
    row signing_identity "NOT VERIFIED" release "keychain check did not run"
fi

# --- Delivery and quality --------------------------------------------------
tool brew recommended
tool gh recommended
present swiftlint optional
present swiftformat optional
present fastlane optional

# --- Backend ---------------------------------------------------------------
if [ "$BACKEND" -eq 1 ] || [ -d "$PROJECT_DIR/supabase" ]; then
    tool supabase backend
    if command -v docker >/dev/null 2>&1; then
        row container_runtime "OK" backend "docker command found, running state not checked"
    else
        row container_runtime "MISSING" backend "docker command not found"
    fi
    tool deno backend
fi
