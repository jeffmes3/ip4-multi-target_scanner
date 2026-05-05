#!/usr/bin/env bash
#
# multi_ip_finder.sh
#
# Interactive IPv4 scanner for files and folders.
# Scans selected files/folders, extracts IPv4 addresses, and saves results
# to TXT and CSV reports.
#
# SPDX-License-Identifier: MIT

set -euo pipefail

VERSION="1.0.0"

OUTPUT_DIR="reports"
FILE_TARGETS=()
FOLDER_TARGETS=()

TXT_ROWS_TMP=""
CSV_ROWS_TMP=""

# Strict IPv4 pattern. This script uses Perl for safer boundary handling.
IP_PATTERN='(?:25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)\.(?:25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)\.(?:25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)\.(?:25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)'

usage() {
    cat <<EOF
multi_ip_finder.sh v${VERSION}

Interactive IPv4 scanner for files and folders.

Usage:
  ./scripts/multi_ip_finder.sh
  ./scripts/multi_ip_finder.sh -o reports

Options:
  -o, --output-dir DIR   Directory where TXT and CSV reports will be saved
  -h, --help             Show this help message
  -v, --version          Show version

Examples:
  ./scripts/multi_ip_finder.sh
  ./scripts/multi_ip_finder.sh --output-dir scan_results

Note:
  Only scan files and folders you are authorized to review.
EOF
}

cleanup() {
    [[ -n "${TXT_ROWS_TMP:-}" && -f "$TXT_ROWS_TMP" ]] && rm -f "$TXT_ROWS_TMP"
    [[ -n "${CSV_ROWS_TMP:-}" && -f "$CSV_ROWS_TMP" ]] && rm -f "$CSV_ROWS_TMP"
}

trap cleanup EXIT

require_command() {
    local command_name="$1"

    if ! command -v "$command_name" >/dev/null 2>&1; then
        echo "Error: required command not found: $command_name" >&2
        exit 1
    fi
}

check_dependencies() {
    require_command "bash"
    require_command "find"
    require_command "mktemp"
    require_command "perl"
    require_command "sort"
    require_command "wc"
}

parse_args() {
    while [[ $# -gt 0 ]]; do
        case "$1" in
            -o|--output-dir)
                if [[ $# -lt 2 ]]; then
                    echo "Error: missing output directory after $1." >&2
                    exit 1
                fi
                OUTPUT_DIR="$2"
                shift 2
                ;;
            -h|--help)
                usage
                exit 0
                ;;
            -v|--version)
                echo "multi_ip_finder.sh v${VERSION}"
                exit 0
                ;;
            *)
                echo "Unknown option: $1" >&2
                usage
                exit 1
                ;;
        esac
    done
}

normalize_path() {
    local input="$1"

    if [[ "$input" == "~" ]]; then
        printf "%s" "$HOME"
    elif [[ "$input" == "~/"* ]]; then
        printf "%s/%s" "$HOME" "${input#~/}"
    else
        printf "%s" "$input"
    fi
}

csv_escape() {
    local value="$1"
    value="${value//\"/\"\"}"
    printf '"%s"' "$value"
}

contains_item() {
    local needle="$1"
    shift || true

    local item
    for item in "$@"; do
        [[ "$item" == "$needle" ]] && return 0
    done

    return 1
}

classify_ip() {
    local ip="$1"

    if [[ "$ip" =~ ^10\. ]]; then
        echo "Private"
    elif [[ "$ip" =~ ^172\.(1[6-9]|2[0-9]|3[0-1])\. ]]; then
        echo "Private"
    elif [[ "$ip" =~ ^192\.168\. ]]; then
        echo "Private"
    elif [[ "$ip" =~ ^127\. ]]; then
        echo "Loopback"
    elif [[ "$ip" =~ ^169\.254\. ]]; then
        echo "Link-local"
    elif [[ "$ip" =~ ^22[4-9]\. || "$ip" =~ ^23[0-9]\. ]]; then
        echo "Multicast"
    elif [[ "$ip" =~ ^0\. ]]; then
        echo "Reserved"
    elif [[ "$ip" == "255.255.255.255" ]]; then
        echo "Broadcast"
    else
        echo "Public/External"
    fi
}

ask_yes_no() {
    local prompt="$1"
    local default_answer="${2:-no}"
    local answer

    while true; do
        read -r -p "$prompt" answer

        if [[ -z "$answer" ]]; then
            [[ "$default_answer" == "yes" ]] && return 0
            [[ "$default_answer" == "no" ]] && return 1
        fi

        case "$answer" in
            y|Y|yes|YES|Yes)
                return 0
                ;;
            n|N|no|NO|No)
                return 1
                ;;
            *)
                echo "Please enter yes or no."
                ;;
        esac
    done
}

show_targets() {
    echo
    echo "=============================="
    echo " Selected Scan Targets"
    echo "=============================="

    echo
    echo "Files selected: ${#FILE_TARGETS[@]}"
    if [[ ${#FILE_TARGETS[@]} -eq 0 ]]; then
        echo "  None"
    else
        local file
        for file in "${FILE_TARGETS[@]}"; do
            echo "  [FILE]   $file"
        done
    fi

    echo
    echo "Folders selected: ${#FOLDER_TARGETS[@]}"
    if [[ ${#FOLDER_TARGETS[@]} -eq 0 ]]; then
        echo "  None"
    else
        local folder
        for folder in "${FOLDER_TARGETS[@]}"; do
            echo "  [FOLDER] $folder"
        done
    fi

    echo
}

add_file() {
    local path

    read -r -p "Enter file path: " path
    path="$(normalize_path "$path")"

    if [[ ! -f "$path" ]]; then
        echo "Invalid file: $path"
        return
    fi

    if contains_item "$path" "${FILE_TARGETS[@]}"; then
        echo "File already selected: $path"
        return
    fi

    FILE_TARGETS+=("$path")
    echo "Added file: $path"
}

add_folder() {
    local path

    read -r -p "Enter folder path: " path
    path="$(normalize_path "$path")"

    if [[ ! -d "$path" ]]; then
        echo "Invalid folder: $path"
        return
    fi

    if contains_item "$path" "${FOLDER_TARGETS[@]}"; then
        echo "Folder already selected: $path"
        return
    fi

    FOLDER_TARGETS+=("$path")
    echo "Added folder: $path"
}

write_csv_row() {
    local file_path="$1"
    local line_number="$2"
    local ip_address="$3"
    local ip_type="$4"
    local target_type="$5"

    {
        csv_escape "$file_path"
        printf ","
        csv_escape "$line_number"
        printf ","
        csv_escape "$ip_address"
        printf ","
        csv_escape "$ip_type"
        printf ","
        csv_escape "$target_type"
        printf "\n"
    } >> "$CSV_ROWS_TMP"
}

scan_file() {
    local file="$1"
    local target_type="$2"
    local line_number
    local ip
    local ip_type

    [[ -r "$file" ]] || return 0

    while IFS=: read -r line_number ip; do
        [[ -n "${line_number:-}" && -n "${ip:-}" ]] || continue

        ip_type="$(classify_ip "$ip")"

        printf "%s:%s:%s [%s] (%s)\n" \
            "$file" \
            "$line_number" \
            "$ip" \
            "$ip_type" \
            "$target_type" >> "$TXT_ROWS_TMP"

        write_csv_row "$file" "$line_number" "$ip" "$ip_type" "$target_type"

    done < <(
        perl -ne 'while (/(?<![\d.])('"$IP_PATTERN"')(?![\d.])/g) { print "$.:$1\n"; }' "$file" 2>/dev/null || true
    )
}

scan_folder() {
    local folder="$1"
    local file

    while IFS= read -r -d '' file; do
        scan_file "$file" "Folder"
    done < <(
        find "$folder" \
            -type d \( \
                -name ".git" -o \
                -name "node_modules" -o \
                -name "__pycache__" -o \
                -name ".cache" -o \
                -name ".venv" -o \
                -name "venv" -o \
                -name "dist" -o \
                -name "build" \
            \) -prune \
            -o -type f -print0 2>/dev/null || true
    )
}

run_scan() {
    if [[ ${#FILE_TARGETS[@]} -eq 0 && ${#FOLDER_TARGETS[@]} -eq 0 ]]; then
        echo "No files or folders selected."
        return
    fi

    mkdir -p "$OUTPUT_DIR"

    local timestamp
    local txt_output
    local csv_output
    local sorted_txt_tmp
    local sorted_csv_tmp
    local result_count

    timestamp="$(date +"%Y%m%d_%H%M%S")"
    txt_output="${OUTPUT_DIR}/ip_scan_results_${timestamp}.txt"
    csv_output="${OUTPUT_DIR}/ip_scan_results_${timestamp}.csv"

    TXT_ROWS_TMP="$(mktemp)"
    CSV_ROWS_TMP="$(mktemp)"
    sorted_txt_tmp="$(mktemp)"
    sorted_csv_tmp="$(mktemp)"

    echo
    echo "Starting IPv4 scan..."
    echo

    local file
    for file in "${FILE_TARGETS[@]}"; do
        scan_file "$file" "File"
    done

    local folder
    for folder in "${FOLDER_TARGETS[@]}"; do
        scan_folder "$folder"
    done

    sort -u "$TXT_ROWS_TMP" > "$sorted_txt_tmp"
    sort -u "$CSV_ROWS_TMP" > "$sorted_csv_tmp"

    result_count="$(wc -l < "$sorted_txt_tmp" | tr -d ' ')"

    {
        echo "IPv4 Scan Results"
        echo "Generated: $(date)"
        echo "Output TXT: $txt_output"
        echo "Output CSV: $csv_output"
        echo "Total unique results: $result_count"
        echo "========================================"
        echo

        if [[ "$result_count" -gt 0 ]]; then
            cat "$sorted_txt_tmp"
        else
            echo "No IPv4 addresses found."
        fi
    } > "$txt_output"

    {
        echo '"file_path","line_number","ip_address","ip_type","target_type"'
        cat "$sorted_csv_tmp"
    } > "$csv_output"

    rm -f "$sorted_txt_tmp" "$sorted_csv_tmp"

    echo "Scan complete."
    echo "Unique results found: $result_count"
    echo
    echo "TXT report saved to: $txt_output"
    echo "CSV report saved to: $csv_output"
}

prompt_after_add() {
    show_targets

    if ask_yes_no "Add another file or folder? [y/N]: " "no"; then
        return
    fi

    if ask_yes_no "Run scan with selected targets now? [Y/n]: " "yes"; then
        run_scan
        exit 0
    fi
}

main_menu() {
    while true; do
        echo
        echo "=============================="
        echo " IPv4 Multi-Target Scanner"
        echo "=============================="
        echo "1) Add a file"
        echo "2) Add a folder"
        echo "3) Show selected targets"
        echo "4) Start scan"
        echo "5) Exit"
        echo

        read -r -p "Choose an option: " choice

        case "$choice" in
            1)
                add_file
                prompt_after_add
                ;;
            2)
                add_folder
                prompt_after_add
                ;;
            3)
                show_targets
                ;;
            4)
                show_targets
                if ask_yes_no "Run scan with selected targets? [Y/n]: " "yes"; then
                    run_scan
                    exit 0
                fi
                ;;
            5)
                echo "Exiting."
                exit 0
                ;;
            *)
                echo "Invalid option."
                ;;
        esac
    done
}

main() {
    parse_args "$@"
    check_dependencies

    echo "=============================="
    echo " IPv4 Multi-Target Scanner"
    echo "=============================="
    echo "Only scan files and folders you are authorized to review."

    main_menu
}

main "$@"
