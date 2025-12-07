#!/bin/bash
#===============================================================================
#
#          FILE: push-to-github.sh
#
#         USAGE: ./push-to-github.sh [OPTIONS]
#                ./push-to-github.sh -h (for help)
#                ./push-to-github.sh -m "commit message" -u "github-url"
#
#   DESCRIPTION: Enhanced Git workflow automation script demonstrating
#                comprehensive Bash programming features for RHCSA EX200
#                exam preparation and practice.
#
#       OPTIONS: See show_help() function or run with -h flag
#
#  REQUIREMENTS: git, bash 4.0+
#
#        AUTHOR: RHCSA Lab Practice
#       VERSION: 2.0
#       CREATED: 2024
#
#===============================================================================

#===============================================================================
# SECTION 1: STRICT MODE & SHELL OPTIONS
# Purpose: Enable strict error handling (RHCSA: Understanding shell options)
#===============================================================================
set -o errexit   # Exit on error (same as set -e)
set -o nounset   # Exit on undefined variable (same as set -u)
set -o pipefail  # Pipe fails on first error

#===============================================================================
# SECTION 2: READONLY CONSTANTS
# Purpose: Define immutable values (RHCSA: Variables and constants)
#===============================================================================
readonly VERSION="2.0"
readonly SCRIPT_NAME=$(basename "$0")
readonly SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
readonly DEFAULT_BRANCH="main"
readonly MAX_RETRIES=3
readonly RETRY_DELAY=2
readonly LOG_FILE="${SCRIPT_DIR}/git-push.log"
readonly TEMP_DIR="/tmp/push-github-$$"
readonly CONFIG_FILE="${HOME}/.push-to-github.conf"

# Exit codes (RHCSA: Understanding exit status)
readonly E_SUCCESS=0
readonly E_ERROR=1
readonly E_NO_GIT=2
readonly E_INVALID_URL=3
readonly E_PUSH_FAILED=4
readonly E_USER_ABORT=5
readonly E_MISSING_DEP=6

#===============================================================================
# SECTION 3: COLOR VARIABLES
# Purpose: ANSI escape codes for colored output (RHCSA: Variables)
#===============================================================================
# Using -e flag with echo or $'...' syntax for escape sequences
readonly RED=$'\033[1;31m'
readonly GREEN=$'\033[1;32m'
readonly YELLOW=$'\033[1;33m'
readonly BLUE=$'\033[1;34m'
readonly MAGENTA=$'\033[1;35m'
readonly CYAN=$'\033[1;36m'
readonly WHITE=$'\033[1;37m'
readonly NC=$'\033[0m'  # No Color (reset)
readonly BOLD=$'\033[1m'
readonly UNDERLINE=$'\033[4m'

#===============================================================================
# SECTION 4: GLOBAL VARIABLES
# Purpose: Declare variables used throughout script (RHCSA: Variable scope)
#===============================================================================
# Using declare for explicit typing
declare -g COMMIT_MSG=""
declare -g GITHUB_URL=""
declare -g BRANCH="${DEFAULT_BRANCH}"
declare -g VERBOSE=false
declare -g DRY_RUN=false
declare -g INTERACTIVE=true
declare -g STEP_COUNT=0

# Arrays (RHCSA: Working with arrays)
declare -a IGNORE_PATTERNS=()
declare -a STAGED_FILES=()
declare -a COMMON_IGNORES=(
    "node_modules/"
    ".env"
    "*.log"
    "__pycache__/"
    ".DS_Store"
    "*.pyc"
    ".vscode/"
    ".idea/"
    "vendor/"
    "*.tmp"
)

# Associative array (RHCSA: Bash 4+ feature)
declare -A GIT_STATUS_MAP=(
    ["M"]="Modified"
    ["A"]="Added"
    ["D"]="Deleted"
    ["R"]="Renamed"
    ["C"]="Copied"
    ["U"]="Unmerged"
    ["?"]="Untracked"
)

#===============================================================================
# SECTION 5: FUNCTION DEFINITIONS
# Purpose: Modular code organization (RHCSA: Shell functions)
#===============================================================================

#-------------------------------------------------------------------------------
# Function: show_help
# Description: Display usage information (RHCSA: Here documents)
# Arguments: None
# Returns: None
#-------------------------------------------------------------------------------
show_help() {
    # Using here document (heredoc) for multi-line text
    cat << 'HELP_EOF'
╔═══════════════════════════════════════════════════════════════════════════════╗
║                         PUSH TO GITHUB - HELP                                  ║
╚═══════════════════════════════════════════════════════════════════════════════╝

USAGE:
    ./push-to-github.sh [OPTIONS]
    ./push-to-github.sh                    # Interactive mode
    ./push-to-github.sh -m "message" -u URL  # Non-interactive mode

OPTIONS:
    -h, --help          Show this help message and exit
    -v, --version       Show script version
    -V, --verbose       Enable verbose output
    -d, --dry-run       Show what would be done without executing
    -b BRANCH           Specify branch name (default: main)
    -m MESSAGE          Commit message
    -u URL              GitHub repository URL
    -i PATTERN          Add pattern to .gitignore (can be used multiple times)
    -c CONFIG           Use custom config file
    -n, --non-interactive  Run without prompts (requires -m and -u)

EXAMPLES:
    ./push-to-github.sh
    ./push-to-github.sh -m "Initial commit" -u git@github.com:user/repo.git
    ./push-to-github.sh -b develop -m "Feature update" -u URL
    ./push-to-github.sh -i "*.log" -i "temp/" -m "Add ignores"
    ./push-to-github.sh --dry-run -m "Test commit"

EXIT CODES:
    0 - Success
    1 - General error
    2 - Git not installed
    3 - Invalid URL
    4 - Push failed
    5 - User aborted
    6 - Missing dependency

HELP_EOF
}

#-------------------------------------------------------------------------------
# Function: show_version
# Description: Display version information
# Arguments: None
# Returns: None
#-------------------------------------------------------------------------------
show_version() {
    echo "${SCRIPT_NAME} version ${VERSION}"
}

#-------------------------------------------------------------------------------
# Function: log_message
# Description: Write to log file with timestamp (RHCSA: Logging and redirection)
# Arguments: $1 - Log level (INFO, WARN, ERROR, DEBUG)
#            $2 - Message
# Returns: None
#-------------------------------------------------------------------------------
log_message() {
    local level="${1:-INFO}"
    local message="${2:-No message provided}"
    local timestamp
    
    # Command substitution (RHCSA: $() syntax)
    timestamp=$(date +"%Y-%m-%d %H:%M:%S")
    
    # Append to log file (RHCSA: Output redirection >>)
    echo "[${timestamp}] [${level}] ${message}" >> "${LOG_FILE}"
    
    # Also print to stderr if verbose mode
    if [[ "${VERBOSE}" == true ]]; then
        echo "[${level}] ${message}" >&2
    fi
}

#-------------------------------------------------------------------------------
# Function: print_message
# Description: Print colored messages (RHCSA: echo command options)
# Arguments: $1 - Color variable
#            $2 - Message
# Returns: None
#-------------------------------------------------------------------------------
print_message() {
    local color="${1}"
    local message="${2}"
    # Using printf for better portability
    printf "%b%s%b\n" "${color}" "${message}" "${NC}"
}

#-------------------------------------------------------------------------------
# Function: print_error
# Description: Print error messages to stderr (RHCSA: stderr redirection)
# Arguments: $1 - Error message
# Returns: None
#-------------------------------------------------------------------------------
print_error() {
    local message="${1}"
    # Redirect to stderr using >&2
    printf "%b[ERROR]%b %s\n" "${RED}" "${NC}" "${message}" >&2
    log_message "ERROR" "${message}"
}

#-------------------------------------------------------------------------------
# Function: print_success
# Description: Print success messages
# Arguments: $1 - Success message
# Returns: None
#-------------------------------------------------------------------------------
print_success() {
    local message="${1}"
    printf "%b[SUCCESS]%b %s\n" "${GREEN}" "${NC}" "${message}"
    log_message "INFO" "${message}"
}

#-------------------------------------------------------------------------------
# Function: print_warning
# Description: Print warning messages
# Arguments: $1 - Warning message
# Returns: None
#-------------------------------------------------------------------------------
print_warning() {
    local message="${1}"
    printf "%b[WARNING]%b %s\n" "${YELLOW}" "${NC}" "${message}"
    log_message "WARN" "${message}"
}

#-------------------------------------------------------------------------------
# Function: print_step
# Description: Print step number and description (RHCSA: Arithmetic)
# Arguments: $1 - Step description
# Returns: None
#-------------------------------------------------------------------------------
print_step() {
    local description="${1}"
    # Arithmetic expansion (RHCSA: (( )) and $(( )))
    # NOTE: Using $(( )) instead of (( )) with ++ because with set -e,
    # ((var++)) returns exit code 1 when var=0 (0 is "false" in bash)
    STEP_COUNT=$((STEP_COUNT + 1))
    printf "\n%b═══ STEP %d: %s ═══%b\n" "${CYAN}" "${STEP_COUNT}" "${description}" "${NC}"
    log_message "INFO" "Step ${STEP_COUNT}: ${description}"
}

#-------------------------------------------------------------------------------
# Function: print_banner
# Description: Print decorative banner (RHCSA: Here documents)
# Arguments: None
# Returns: None
#-------------------------------------------------------------------------------
print_banner() {
    # Here document with variable expansion
    cat << EOF
${CYAN}
╔═══════════════════════════════════════════════════════════════════════════════╗
║                                                                               ║
║   ${WHITE}██████╗ ██╗   ██╗███████╗██╗  ██╗    ████████╗ ██████╗                      ${CYAN}║
║   ${WHITE}██╔══██╗██║   ██║██╔════╝██║  ██║    ╚══██╔══╝██╔═══██╗                     ${CYAN}║
║   ${WHITE}██████╔╝██║   ██║███████╗███████║       ██║   ██║   ██║                     ${CYAN}║
║   ${WHITE}██╔═══╝ ██║   ██║╚════██║██╔══██║       ██║   ██║   ██║                     ${CYAN}║
║   ${WHITE}██║     ╚██████╔╝███████║██║  ██║       ██║   ╚██████╔╝                     ${CYAN}║
║   ${WHITE}╚═╝      ╚═════╝ ╚══════╝╚═╝  ╚═╝       ╚═╝    ╚═════╝                      ${CYAN}║
║                                                                               ║
║   ${YELLOW}██████╗ ██╗████████╗██╗  ██╗██╗   ██╗██████╗                                ${CYAN}║
║   ${YELLOW}██╔════╝ ██║╚══██╔══╝██║  ██║██║   ██║██╔══██╗                              ${CYAN}║
║   ${YELLOW}██║  ███╗██║   ██║   ███████║██║   ██║██████╔╝                              ${CYAN}║
║   ${YELLOW}██║   ██║██║   ██║   ██╔══██║██║   ██║██╔══██╗                              ${CYAN}║
║   ${YELLOW}╚██████╔╝██║   ██║   ██║  ██║╚██████╔╝██████╔╝                              ${CYAN}║
║   ${YELLOW}╚═════╝ ╚═╝   ╚═╝   ╚═╝  ╚═╝ ╚═════╝ ╚═════╝                               ${CYAN}║
║                                                                               ║
║                         ${GREEN}Version: ${VERSION} - RHCSA Lab Practice${CYAN}                     ║
║                                                                               ║
╚═══════════════════════════════════════════════════════════════════════════════╝
${NC}
EOF
}

#-------------------------------------------------------------------------------
# Function: check_dependencies
# Description: Verify required tools are installed (RHCSA: Command validation)
# Arguments: None
# Returns: 0 on success, exits on failure
#-------------------------------------------------------------------------------
check_dependencies() {
    local -a required_commands=("git" "date" "cat" "mkdir" "rm")
    local missing_deps=()
    
    print_step "Checking Dependencies"
    
    # For loop (RHCSA: Looping through arrays)
    for cmd in "${required_commands[@]}"; do
        # Check if command exists (RHCSA: command -v)
        if ! command -v "${cmd}" &> /dev/null; then
            missing_deps+=("${cmd}")
            print_error "Missing required command: ${cmd}"
        else
            print_message "${GREEN}" "  ✓ ${cmd} found: $(command -v "${cmd}")"
        fi
    done
    
    # Check array length (RHCSA: ${#array[@]})
    if [[ ${#missing_deps[@]} -gt 0 ]]; then
        print_error "Missing dependencies: ${missing_deps[*]}"
        exit "${E_MISSING_DEP}"
    fi
    
    # Check git version using command substitution
    local git_version
    git_version=$(git --version | cut -d' ' -f3)
    print_message "${GREEN}" "  ✓ Git version: ${git_version}"
    
    print_success "All dependencies satisfied"
    return "${E_SUCCESS}"
}

#-------------------------------------------------------------------------------
# Function: create_temp_dir
# Description: Create temporary directory (RHCSA: Directory operations)
# Arguments: None
# Returns: 0 on success
#-------------------------------------------------------------------------------
create_temp_dir() {
    # Test if directory exists (RHCSA: File test operators)
    if [[ ! -d "${TEMP_DIR}" ]]; then
        mkdir -p "${TEMP_DIR}"
        log_message "DEBUG" "Created temp directory: ${TEMP_DIR}"
    fi
}

#-------------------------------------------------------------------------------
# Function: cleanup
# Description: Cleanup on exit (RHCSA: trap command)
# Arguments: None
# Returns: None
#-------------------------------------------------------------------------------
cleanup() {
    local exit_code=$?
    
    echo ""  # Add newline before cleanup message
    print_message "${YELLOW}" "🧹 Performing cleanup..."
    
    # Remove temporary directory if it exists
    if [[ -d "${TEMP_DIR}" ]]; then
        rm -rf "${TEMP_DIR}"
        log_message "DEBUG" "Removed temp directory: ${TEMP_DIR}"
    fi
    
    # Log script completion
    if [[ ${exit_code} -eq 0 ]]; then
        log_message "INFO" "Script completed successfully"
    else
        log_message "ERROR" "Script exited with code: ${exit_code}"
    fi
    
    print_message "${CYAN}" "📋 Log file: ${LOG_FILE}"
    
    # Return the original exit code
    exit "${exit_code}"
}

#-------------------------------------------------------------------------------
# Function: handle_interrupt
# Description: Handle Ctrl+C interrupt (RHCSA: Signal handling)
# Arguments: None
# Returns: None
#-------------------------------------------------------------------------------
handle_interrupt() {
    echo ""  # New line after ^C
    print_warning "Script interrupted by user (SIGINT)"
    exit "${E_USER_ABORT}"
}

#-------------------------------------------------------------------------------
# Function: handle_error
# Description: Handle errors (RHCSA: Error handling)
# Arguments: $1 - Line number
# Returns: None
#-------------------------------------------------------------------------------
handle_error() {
    local line_number="${1}"
    print_error "Error occurred on line ${line_number}"
    exit "${E_ERROR}"
}

#-------------------------------------------------------------------------------
# Function: confirm_action
# Description: Ask for yes/no confirmation (RHCSA: User input)
# Arguments: $1 - Question to ask
#            $2 - Default answer (y/n, optional)
# Returns: 0 for yes, 1 for no
#-------------------------------------------------------------------------------
confirm_action() {
    local question="${1}"
    local default="${2:-n}"
    local prompt
    local answer
    
    # Build prompt string based on default
    if [[ "${default}" == "y" ]]; then
        prompt="[Y/n]"
    else
        prompt="[y/N]"
    fi
    
    # Skip confirmation in non-interactive mode
    if [[ "${INTERACTIVE}" == false ]]; then
        return 0
    fi
    
    # Read with timeout (RHCSA: read options)
    while true; do
        read -r -p "${question} ${prompt}: " answer
        
        # Use default if empty (RHCSA: Parameter expansion)
        answer="${answer:-${default}}"
        
        # Convert to lowercase (RHCSA: String manipulation)
        answer="${answer,,}"
        
        # Case statement (RHCSA: case...esac)
        case "${answer}" in
            y|yes)
                return 0
                ;;
            n|no)
                return 1
                ;;
            *)
                print_warning "Please answer yes or no"
                ;;
        esac
    done
}

#-------------------------------------------------------------------------------
# Function: validate_url
# Description: Validate GitHub URL format (RHCSA: Pattern matching)
# Arguments: $1 - URL to validate
# Returns: 0 if valid, 1 if invalid
#-------------------------------------------------------------------------------
validate_url() {
    local url="${1}"
    
    # Check if URL is empty (RHCSA: String tests)
    if [[ -z "${url}" ]]; then
        print_error "URL cannot be empty"
        return 1
    fi
    
    # Pattern matching with [[ ]] (RHCSA: Extended test)
    # Check for HTTPS or SSH GitHub URL format
    if [[ "${url}" =~ ^https://github\.com/[a-zA-Z0-9_-]+/[a-zA-Z0-9_.-]+\.git$ ]] || \
       [[ "${url}" =~ ^git@github\.com:[a-zA-Z0-9_-]+/[a-zA-Z0-9_.-]+\.git$ ]] || \
       [[ "${url}" =~ ^https://github\.com/[a-zA-Z0-9_-]+/[a-zA-Z0-9_.-]+$ ]]; then
        print_success "URL format is valid"
        return 0
    else
        print_warning "URL may not be a standard GitHub format, but continuing..."
        return 0
    fi
}

#-------------------------------------------------------------------------------
# Function: extract_repo_name
# Description: Extract repository name from URL (RHCSA: String manipulation)
# Arguments: $1 - GitHub URL
# Returns: Echoes repo name
#-------------------------------------------------------------------------------
extract_repo_name() {
    local url="${1}"
    local repo_name
    
    # String manipulation (RHCSA: Parameter expansion)
    # Remove everything up to last /
    repo_name="${url##*/}"
    # Remove .git suffix if present
    repo_name="${repo_name%.git}"
    
    echo "${repo_name}"
}

#-------------------------------------------------------------------------------
# Function: init_git_repo
# Description: Initialize Git repository (RHCSA: Conditional execution)
# Arguments: None
# Returns: 0 on success
#-------------------------------------------------------------------------------
init_git_repo() {
    print_step "Initializing Git Repository"
    
    # Check if already a git repo (RHCSA: Directory test)
    if [[ -d ".git" ]]; then
        print_warning "Directory is already a Git repository"
        
        # Show current status
        local current_branch
        current_branch=$(git branch --show-current 2>/dev/null || echo "unknown")
        print_message "${CYAN}" "  Current branch: ${current_branch}"
        
        if confirm_action "Continue with existing repository?"; then
            return 0
        else
            exit "${E_USER_ABORT}"
        fi
    fi
    
    # Dry run check (RHCSA: Conditional logic)
    if [[ "${DRY_RUN}" == true ]]; then
        print_message "${YELLOW}" "[DRY RUN] Would execute: git init"
        return 0
    fi
    
    # Initialize repository
    if git init; then
        print_success "Git repository initialized"
        log_message "INFO" "Git repository initialized in $(pwd)"
    else
        print_error "Failed to initialize Git repository"
        return 1
    fi
}

#-------------------------------------------------------------------------------
# Function: manage_gitignore
# Description: Manage .gitignore file (RHCSA: File operations, loops)
# Arguments: None
# Returns: 0 on success
#-------------------------------------------------------------------------------
manage_gitignore() {
    print_step "Managing .gitignore"
    
    local gitignore_file=".gitignore"
    local choice
    local pattern
    
    # Check if .gitignore exists (RHCSA: File test -f)
    if [[ -f "${gitignore_file}" ]]; then
        print_message "${CYAN}" "Existing .gitignore contents:"
        echo "─────────────────────────────────"
        # Using cat with line numbers (RHCSA: text processing)
        cat -n "${gitignore_file}"
        echo "─────────────────────────────────"
    else
        print_message "${YELLOW}" "No .gitignore file found"
        
        if confirm_action "Create .gitignore file?" "y"; then
            touch "${gitignore_file}"
            print_success "Created ${gitignore_file}"
        fi
    fi
    
    # Check if patterns were provided via command line
    if [[ ${#IGNORE_PATTERNS[@]} -gt 0 ]]; then
        print_message "${CYAN}" "Adding command-line patterns to .gitignore..."
        
        # For loop to add patterns (RHCSA: Array iteration)
        for pattern in "${IGNORE_PATTERNS[@]}"; do
            # Check if pattern already exists (RHCSA: grep with exit code)
            if ! grep -qxF "${pattern}" "${gitignore_file}" 2>/dev/null; then
                echo "${pattern}" >> "${gitignore_file}"
                print_message "${GREEN}" "  ✓ Added: ${pattern}"
            else
                print_message "${YELLOW}" "  ⚠ Already exists: ${pattern}"
            fi
        done
        
        return 0
    fi
    
    # Skip interactive gitignore management in non-interactive mode
    if [[ "${INTERACTIVE}" == false ]]; then
        return 0
    fi
    
    # Interactive menu using select (RHCSA: select statement)
    PS3="Select an option: "
    
    local -a menu_options=(
        "Add common patterns"
        "Add custom pattern"
        "View current .gitignore"
        "Remove a pattern"
        "Continue to next step"
    )
    
    while true; do
        echo ""
        print_message "${CYAN}" "📝 .gitignore Management Menu:"
        
        select choice in "${menu_options[@]}"; do
            case "${REPLY}" in
                1)  # Add common patterns
                    print_message "${CYAN}" "Common patterns available:"
                    
                    # Indexed for loop (RHCSA: C-style for loop)
                    for ((i=0; i<${#COMMON_IGNORES[@]}; i++)); do
                        printf "  %2d. %s\n" "$((i+1))" "${COMMON_IGNORES[i]}"
                    done
                    
                    read -r -p "Enter numbers to add (space-separated, or 'all'): " selections
                    
                    if [[ "${selections}" == "all" ]]; then
                        for pattern in "${COMMON_IGNORES[@]}"; do
                            if ! grep -qxF "${pattern}" "${gitignore_file}" 2>/dev/null; then
                                echo "${pattern}" >> "${gitignore_file}"
                                print_message "${GREEN}" "  ✓ Added: ${pattern}"
                            fi
                        done
                    else
                        # Process space-separated numbers
                        for num in ${selections}; do
                            # Arithmetic comparison (RHCSA: Integer tests)
                            if [[ "${num}" =~ ^[0-9]+$ ]] && \
                               [[ "${num}" -ge 1 ]] && \
                               [[ "${num}" -le ${#COMMON_IGNORES[@]} ]]; then
                                pattern="${COMMON_IGNORES[$((num-1))]}"
                                if ! grep -qxF "${pattern}" "${gitignore_file}" 2>/dev/null; then
                                    echo "${pattern}" >> "${gitignore_file}"
                                    print_message "${GREEN}" "  ✓ Added: ${pattern}"
                                fi
                            fi
                        done
                    fi
                    break
                    ;;
                2)  # Add custom pattern
                    read -r -p "Enter pattern to ignore: " pattern
                    if [[ -n "${pattern}" ]]; then
                        echo "${pattern}" >> "${gitignore_file}"
                        print_message "${GREEN}" "  ✓ Added: ${pattern}"
                    fi
                    break
                    ;;
                3)  # View current
                    if [[ -f "${gitignore_file}" ]] && [[ -s "${gitignore_file}" ]]; then
                        echo "─────────────────────────────────"
                        cat -n "${gitignore_file}"
                        echo "─────────────────────────────────"
                    else
                        print_warning ".gitignore is empty or doesn't exist"
                    fi
                    break
                    ;;
                4)  # Remove pattern
                    if [[ -f "${gitignore_file}" ]]; then
                        read -r -p "Enter pattern to remove: " pattern
                        if [[ -n "${pattern}" ]]; then
                            # Create temp file and filter (RHCSA: grep -v)
                            grep -vxF "${pattern}" "${gitignore_file}" > "${TEMP_DIR}/gitignore.tmp" 2>/dev/null || true
                            mv "${TEMP_DIR}/gitignore.tmp" "${gitignore_file}"
                            print_success "Removed: ${pattern}"
                        fi
                    fi
                    break
                    ;;
                5)  # Continue
                    return 0
                    ;;
                *)
                    print_warning "Invalid option. Please select 1-5."
                    break
                    ;;
            esac
        done
    done
}

#-------------------------------------------------------------------------------
# Function: stage_files
# Description: Add files to staging area (RHCSA: Git operations)
# Arguments: None
# Returns: 0 on success
#-------------------------------------------------------------------------------
stage_files() {
    print_step "Staging Files"
    
    local file_count=0
    local status_output
    
    # Get git status in porcelain format (RHCSA: Command substitution)
    status_output=$(git status --porcelain 2>/dev/null)
    
    # Check if there are any changes
    if [[ -z "${status_output}" ]]; then
        print_warning "No changes detected to stage"
        return 0
    fi
    
    # Display status with interpretation (RHCSA: While loop with read)
    print_message "${CYAN}" "📁 Files with changes:"
    echo "─────────────────────────────────────────────"
    
    # Process each line of status (RHCSA: While read loop with IFS)
    while IFS= read -r line; do
        if [[ -n "${line}" ]]; then
            local status_code="${line:0:2}"
            local filename="${line:3}"
            local status_desc=""
            
            # Get status description from associative array
            local first_char="${status_code:0:1}"
            first_char="${first_char// /}"  # Remove spaces
            
            if [[ -n "${first_char}" ]] && [[ -v "GIT_STATUS_MAP[${first_char}]" ]]; then
                status_desc="${GIT_STATUS_MAP[${first_char}]}"
            else
                status_desc="Changed"
            fi
            
            printf "  %s%-12s%s %s\n" "${YELLOW}" "[${status_desc}]" "${NC}" "${filename}"
            file_count=$((file_count + 1))
        fi
    done <<< "${status_output}"
    
    echo "─────────────────────────────────────────────"
    print_message "${CYAN}" "Total files: ${file_count}"
    
    # Confirm before staging
    if [[ "${INTERACTIVE}" == true ]]; then
        if ! confirm_action "Stage all files for commit?" "y"; then
            print_warning "Skipping file staging"
            return 0
        fi
    fi
    
    # Dry run check
    if [[ "${DRY_RUN}" == true ]]; then
        print_message "${YELLOW}" "[DRY RUN] Would execute: git add ."
        return 0
    fi
    
    # Add all files
    if git add .; then
        print_success "All files staged successfully"
        
        # Store staged files in array (RHCSA: Populating arrays)
        while IFS= read -r line; do
            STAGED_FILES+=("${line}")
        done < <(git diff --cached --name-only)
        
        print_message "${GREEN}" "Staged ${#STAGED_FILES[@]} file(s)"
    else
        print_error "Failed to stage files"
        return 1
    fi
}

#-------------------------------------------------------------------------------
# Function: get_commit_message
# Description: Get or validate commit message (RHCSA: Input validation)
# Arguments: None
# Returns: 0 on success
#-------------------------------------------------------------------------------
get_commit_message() {
    print_step "Preparing Commit Message"
    
    # Check if message was provided via command line
    if [[ -n "${COMMIT_MSG}" ]]; then
        print_message "${CYAN}" "Using provided commit message: ${COMMIT_MSG}"
        return 0
    fi
    
    # Interactive prompt for commit message
    local msg=""
    local char_count=0
    
    # While loop with condition (RHCSA: While loop)
    while [[ -z "${msg}" ]]; do
        echo ""
        print_message "${CYAN}" "💬 Enter your commit message:"
        print_message "${YELLOW}" "   (Tip: Use imperative mood, e.g., 'Add feature' not 'Added feature')"
        
        # Read with prompt (RHCSA: read -p)
        read -r -p ">>> " msg
        
        # Validate message (RHCSA: String length)
        char_count=${#msg}
        
        if [[ -z "${msg}" ]]; then
            print_warning "Commit message cannot be empty!"
        elif [[ ${char_count} -lt 3 ]]; then
            print_warning "Commit message too short (minimum 3 characters)"
            msg=""
        elif [[ ${char_count} -gt 72 ]]; then
            print_warning "Commit message exceeds 72 characters (${char_count} chars)"
            if ! confirm_action "Use this message anyway?"; then
                msg=""
            fi
        fi
    done
    
    COMMIT_MSG="${msg}"
    print_success "Commit message set (${char_count} characters)"
}

#-------------------------------------------------------------------------------
# Function: create_commit
# Description: Create git commit (RHCSA: Command execution)
# Arguments: None
# Returns: 0 on success
#-------------------------------------------------------------------------------
create_commit() {
    print_step "Creating Commit"
    
    # Check if there are staged changes
    if ! git diff --cached --quiet 2>/dev/null; then
        print_message "${CYAN}" "Creating commit..."
    else
        print_warning "No staged changes to commit"
        return 0
    fi
    
    # Dry run check
    if [[ "${DRY_RUN}" == true ]]; then
        print_message "${YELLOW}" "[DRY RUN] Would execute: git commit -m \"${COMMIT_MSG}\""
        return 0
    fi
    
    # Create commit
    if git commit -m "${COMMIT_MSG}"; then
        print_success "Commit created successfully"
        
        # Show commit info (RHCSA: Command substitution)
        local commit_hash
        local commit_date
        commit_hash=$(git rev-parse --short HEAD)
        commit_date=$(git log -1 --format="%ci")
        
        print_message "${GREEN}" "  Commit: ${commit_hash}"
        print_message "${GREEN}" "  Date: ${commit_date}"
        print_message "${GREEN}" "  Message: ${COMMIT_MSG}"
    else
        print_error "Failed to create commit"
        return 1
    fi
}

#-------------------------------------------------------------------------------
# Function: get_github_url
# Description: Get and validate GitHub URL (RHCSA: Input handling)
# Arguments: None
# Returns: 0 on success
#-------------------------------------------------------------------------------
get_github_url() {
    print_step "Configuring Remote Repository"
    
    # Check if URL was provided via command line
    if [[ -n "${GITHUB_URL}" ]]; then
        print_message "${CYAN}" "Using provided URL: ${GITHUB_URL}"
        validate_url "${GITHUB_URL}"
        return 0
    fi
    
    # Check for existing remote
    local existing_remote
    existing_remote=$(git remote get-url origin 2>/dev/null || echo "")
    
    if [[ -n "${existing_remote}" ]]; then
        print_message "${CYAN}" "Existing remote origin: ${existing_remote}"
        
        if confirm_action "Use existing remote?" "y"; then
            GITHUB_URL="${existing_remote}"
            return 0
        fi
    fi
    
    # Interactive URL input
    local url=""
    
    # Until loop (RHCSA: Until loop)
    until [[ -n "${url}" ]] && validate_url "${url}"; do
        echo ""
        print_message "${CYAN}" "🔗 Enter GitHub repository URL:"
        print_message "${YELLOW}" "   Examples:"
        print_message "${YELLOW}" "   - https://github.com/username/repo.git"
        print_message "${YELLOW}" "   - git@github.com:username/repo.git"
        
        read -r -p ">>> " url
        
        if [[ -z "${url}" ]]; then
            print_warning "URL cannot be empty"
        fi
    done
    
    GITHUB_URL="${url}"
    
    # Extract and display repo name (RHCSA: Function calls)
    local repo_name
    repo_name=$(extract_repo_name "${GITHUB_URL}")
    print_message "${GREEN}" "Repository name: ${repo_name}"
}

#-------------------------------------------------------------------------------
# Function: configure_remote
# Description: Configure git remote (RHCSA: Command execution with error handling)
# Arguments: None
# Returns: 0 on success
#-------------------------------------------------------------------------------
configure_remote() {
    print_step "Setting Up Remote Origin"
    
    # Check if remote already exists
    if git remote get-url origin &>/dev/null; then
        local current_url
        current_url=$(git remote get-url origin)
        
        if [[ "${current_url}" == "${GITHUB_URL}" ]]; then
            print_message "${GREEN}" "Remote origin already configured correctly"
            return 0
        fi
        
        print_warning "Different remote origin exists: ${current_url}"
        
        if confirm_action "Replace with new URL?" "y"; then
            if [[ "${DRY_RUN}" == true ]]; then
                print_message "${YELLOW}" "[DRY RUN] Would execute: git remote set-url origin ${GITHUB_URL}"
            else
                git remote set-url origin "${GITHUB_URL}"
                print_success "Remote URL updated"
            fi
        fi
    else
        if [[ "${DRY_RUN}" == true ]]; then
            print_message "${YELLOW}" "[DRY RUN] Would execute: git remote add origin ${GITHUB_URL}"
        else
            git remote add origin "${GITHUB_URL}"
            print_success "Remote origin added"
        fi
    fi
    
    # Verify remote configuration
    print_message "${CYAN}" "Remote configuration:"
    git remote -v
}

#-------------------------------------------------------------------------------
# Function: setup_branch
# Description: Configure branch (RHCSA: Branching logic)
# Arguments: None
# Returns: 0 on success
#-------------------------------------------------------------------------------
setup_branch() {
    print_step "Configuring Branch"
    
    local current_branch
    current_branch=$(git branch --show-current 2>/dev/null || echo "")
    
    # Check if we're on a branch
    if [[ -z "${current_branch}" ]]; then
        print_message "${CYAN}" "No branch exists yet, will create '${BRANCH}'"
    elif [[ "${current_branch}" != "${BRANCH}" ]]; then
        print_warning "Current branch '${current_branch}' differs from target '${BRANCH}'"
        
        if confirm_action "Rename current branch to '${BRANCH}'?" "y"; then
            if [[ "${DRY_RUN}" == true ]]; then
                print_message "${YELLOW}" "[DRY RUN] Would execute: git branch -M ${BRANCH}"
            else
                git branch -M "${BRANCH}"
                print_success "Branch renamed to '${BRANCH}'"
            fi
        fi
    else
        print_message "${GREEN}" "Already on branch '${BRANCH}'"
    fi
    
    # Dry run
    if [[ "${DRY_RUN}" == true ]] && [[ -z "${current_branch}" ]]; then
        print_message "${YELLOW}" "[DRY RUN] Would execute: git branch -M ${BRANCH}"
        return 0
    fi
    
    # Ensure we're on the correct branch
    if [[ -n "${current_branch}" ]] && [[ "${current_branch}" != "${BRANCH}" ]]; then
        git branch -M "${BRANCH}" 2>/dev/null || true
    fi
}

#-------------------------------------------------------------------------------
# Function: push_to_remote
# Description: Push to GitHub with retry logic (RHCSA: Loops, arithmetic)
# Arguments: None
# Returns: 0 on success, 1 on failure
#-------------------------------------------------------------------------------
push_to_remote() {
    print_step "Pushing to GitHub"
    
    local retry_count=0
    local push_success=false
    
    print_message "${CYAN}" "🚀 Pushing to ${GITHUB_URL}..."
    print_message "${CYAN}" "   Branch: ${BRANCH}"
    
    # Dry run check
    if [[ "${DRY_RUN}" == true ]]; then
        print_message "${YELLOW}" "[DRY RUN] Would execute: git push -u origin ${BRANCH}"
        return 0
    fi
    
    # Retry loop with until (RHCSA: Until loop with counter)
    until [[ "${push_success}" == true ]] || [[ ${retry_count} -ge ${MAX_RETRIES} ]]; do
        # Increment counter (RHCSA: Arithmetic)
        # Using $((var + 1)) instead of ((var++)) to avoid exit code 1 when var=0
        retry_count=$((retry_count + 1))
        
        print_message "${CYAN}" "Push attempt ${retry_count}/${MAX_RETRIES}..."
        
        # Attempt push
        if git push -u origin "${BRANCH}" 2>&1; then
            push_success=true
            print_success "Successfully pushed to GitHub!"
        else
            if [[ ${retry_count} -lt ${MAX_RETRIES} ]]; then
                print_warning "Push failed, retrying in ${RETRY_DELAY} seconds..."
                # Sleep before retry (RHCSA: sleep command)
                sleep "${RETRY_DELAY}"
            fi
        fi
    done
    
    # Check final status
    if [[ "${push_success}" == false ]]; then
        print_error "Failed to push after ${MAX_RETRIES} attempts"
        
        print_message "${YELLOW}" "Troubleshooting suggestions:"
        print_message "${YELLOW}" "  1. Check your network connection"
        print_message "${YELLOW}" "  2. Verify SSH keys or HTTPS credentials"
        print_message "${YELLOW}" "  3. Ensure the repository exists on GitHub"
        print_message "${YELLOW}" "  4. Check if you have push permissions"
        
        return 1
    fi
    
    return 0
}

#-------------------------------------------------------------------------------
# Function: show_summary
# Description: Display operation summary (RHCSA: Output formatting)
# Arguments: None
# Returns: None
#-------------------------------------------------------------------------------
show_summary() {
    local repo_name
    repo_name=$(extract_repo_name "${GITHUB_URL}")
    
    echo ""
    print_message "${GREEN}" "╔═══════════════════════════════════════════════════════════════════════════════╗"
    print_message "${GREEN}" "║                           OPERATION COMPLETE                                  ║"
    print_message "${GREEN}" "╠═══════════════════════════════════════════════════════════════════════════════╣"
    
    # Here document for summary (RHCSA: Here documents)
    cat << EOF
${GREEN}║${NC}  Repository  : ${CYAN}${repo_name}${NC}
${GREEN}║${NC}  Branch      : ${CYAN}${BRANCH}${NC}
${GREEN}║${NC}  Remote URL  : ${CYAN}${GITHUB_URL}${NC}
${GREEN}║${NC}  Commit      : ${CYAN}${COMMIT_MSG}${NC}
${GREEN}║${NC}  Files       : ${CYAN}${#STAGED_FILES[@]} file(s) committed${NC}
${GREEN}║${NC}  Log File    : ${CYAN}${LOG_FILE}${NC}
${GREEN}╚═══════════════════════════════════════════════════════════════════════════════╝${NC}
EOF
    
    echo ""
    print_message "${CYAN}" "🎉 Your code is now on GitHub!"
    print_message "${CYAN}" "   View it at: https://github.com/.../${repo_name}"
}

#-------------------------------------------------------------------------------
# Function: load_config
# Description: Load configuration from file (RHCSA: File reading)
# Arguments: $1 - Config file path (optional)
# Returns: 0 on success
#-------------------------------------------------------------------------------
load_config() {
    local config="${1:-${CONFIG_FILE}}"
    
    # Check if config file exists and is readable (RHCSA: File tests)
    if [[ -f "${config}" ]] && [[ -r "${config}" ]]; then
        print_message "${CYAN}" "Loading configuration from: ${config}"
        
        # Source the config file (RHCSA: Sourcing files)
        # shellcheck source=/dev/null
        source "${config}"
        
        log_message "INFO" "Loaded config from ${config}"
    fi
}

#-------------------------------------------------------------------------------
# Function: save_config
# Description: Save current configuration (RHCSA: File writing)
# Arguments: None
# Returns: 0 on success
#-------------------------------------------------------------------------------
save_config() {
    if confirm_action "Save current settings as defaults?" "n"; then
        # Write config using here document (RHCSA: Here document with redirect)
        cat > "${CONFIG_FILE}" << EOF
# Push to GitHub - Configuration File
# Generated: $(date)

DEFAULT_BRANCH="${BRANCH}"
# Add more defaults as needed
EOF
        print_success "Configuration saved to ${CONFIG_FILE}"
    fi
}

#-------------------------------------------------------------------------------
# Function: run_interactive_menu
# Description: Main interactive menu (RHCSA: Select statement)
# Arguments: None
# Returns: Selected action code
#-------------------------------------------------------------------------------
run_interactive_menu() {
    local PS3="Select an action: "
    local choice
    
    local -a main_menu=(
        "🚀 Full Workflow (Init → Push)"
        "📁 Initialize Repository Only"
        "📝 Manage .gitignore"
        "➕ Stage Files"
        "💬 Commit Changes"
        "☁️  Push to GitHub"
        "📊 Show Git Status"
        "❓ Help"
        "🚪 Exit"
    )
    
    echo ""
    print_message "${CYAN}" "═══════════════════════════════════════════"
    print_message "${CYAN}" "           MAIN MENU"
    print_message "${CYAN}" "═══════════════════════════════════════════"
    
    select choice in "${main_menu[@]}"; do
        case "${REPLY}" in
            1) return 1 ;;  # Full workflow
            2) return 2 ;;  # Init only
            3) return 3 ;;  # Gitignore
            4) return 4 ;;  # Stage
            5) return 5 ;;  # Commit
            6) return 6 ;;  # Push
            7) return 7 ;;  # Status
            8) return 8 ;;  # Help
            9) return 9 ;;  # Exit
            *) 
                print_warning "Invalid selection. Please choose 1-9."
                ;;
        esac
    done
}

#-------------------------------------------------------------------------------
# Function: show_git_status
# Description: Display formatted git status (RHCSA: Command output processing)
# Arguments: None
# Returns: None
#-------------------------------------------------------------------------------
show_git_status() {
    print_step "Git Repository Status"
    
    # Check if we're in a git repo
    if ! git rev-parse --git-dir &>/dev/null; then
        print_error "Not a git repository"
        return 1
    fi
    
    echo ""
    print_message "${CYAN}" "📊 Current Status:"
    echo "─────────────────────────────────────────────"
    
    # Branch info
    local branch
    branch=$(git branch --show-current 2>/dev/null || echo "none")
    print_message "${GREEN}" "Branch: ${branch}"
    
    # Remote info
    local remote_url
    remote_url=$(git remote get-url origin 2>/dev/null || echo "not configured")
    print_message "${GREEN}" "Remote: ${remote_url}"
    
    # Commit count
    local commit_count
    commit_count=$(git rev-list --count HEAD 2>/dev/null || echo "0")
    print_message "${GREEN}" "Commits: ${commit_count}"
    
    echo "─────────────────────────────────────────────"
    
    # Detailed status
    git status -s
    
    echo "─────────────────────────────────────────────"
}

#-------------------------------------------------------------------------------
# Function: full_workflow
# Description: Execute complete workflow (RHCSA: Function orchestration)
# Arguments: None
# Returns: 0 on success
#-------------------------------------------------------------------------------
full_workflow() {
    print_message "${CYAN}" "Starting full workflow..."
    
    # Execute all steps in sequence
    init_git_repo || return 1
    manage_gitignore || return 1
    stage_files || return 1
    get_commit_message || return 1
    create_commit || return 1
    get_github_url || return 1
    configure_remote || return 1
    setup_branch || return 1
    push_to_remote || return 1
    show_summary
    
    return 0
}

#===============================================================================
# SECTION 6: ARGUMENT PARSING
# Purpose: Handle command-line options (RHCSA: getopts)
#===============================================================================
parse_arguments() {
    # Convert long options to short options (RHCSA: Argument processing)
    # This is needed because getopts doesn't support long options natively
    local args=()
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --help)        args+=("-h") ;;
            --version)     args+=("-v") ;;
            --verbose)     args+=("-V") ;;
            --dry-run)     args+=("-d") ;;
            --non-interactive) args+=("-n") ;;
            *)             args+=("$1") ;;
        esac
        shift
    done
    set -- "${args[@]}"
    
    # Using getopts for option parsing (RHCSA: getopts builtin)
    while getopts ":hvVdb:m:u:i:c:n" opt; do
        case "${opt}" in
            h)
                show_help
                exit "${E_SUCCESS}"
                ;;
            v)
                show_version
                exit "${E_SUCCESS}"
                ;;
            V)
                VERBOSE=true
                ;;
            d)
                DRY_RUN=true
                print_warning "Dry run mode enabled - no changes will be made"
                ;;
            b)
                BRANCH="${OPTARG}"
                ;;
            m)
                COMMIT_MSG="${OPTARG}"
                ;;
            u)
                GITHUB_URL="${OPTARG}"
                ;;
            i)
                IGNORE_PATTERNS+=("${OPTARG}")
                ;;
            c)
                load_config "${OPTARG}"
                ;;
            n)
                INTERACTIVE=false
                ;;
            :)
                print_error "Option -${OPTARG} requires an argument"
                exit "${E_ERROR}"
                ;;
            \?)
                print_error "Invalid option: -${OPTARG}"
                show_help
                exit "${E_ERROR}"
                ;;
        esac
    done
    
    # Shift processed options (RHCSA: shift command)
    shift $((OPTIND - 1))
    
    # Remaining arguments can be used for additional purposes
    if [[ $# -gt 0 ]]; then
        log_message "DEBUG" "Additional arguments: $*"
    fi
}

#===============================================================================
# SECTION 7: TRAP HANDLERS
# Purpose: Set up signal handlers (RHCSA: trap command)
#===============================================================================
setup_traps() {
    # Trap EXIT for cleanup (RHCSA: trap on EXIT)
    trap cleanup EXIT
    
    # Trap interrupt signal (RHCSA: trap on SIGINT)
    trap handle_interrupt SIGINT
    
    # Trap termination signal (RHCSA: trap on SIGTERM)
    trap handle_interrupt SIGTERM
    
    # Trap errors with line number (RHCSA: trap on ERR)
    trap 'handle_error ${LINENO}' ERR
}

#===============================================================================
# SECTION 8: MAIN FUNCTION
# Purpose: Main entry point (RHCSA: Script organization)
#===============================================================================
main() {
    # Parse command-line arguments
    parse_arguments "$@"
    
    # Set up trap handlers
    setup_traps
    
    # Create temporary directory
    create_temp_dir
    
    # Display banner
    print_banner
    
    # Log script start
    log_message "INFO" "Script started with arguments: $*"
    log_message "INFO" "Working directory: $(pwd)"
    
    # Check dependencies
    check_dependencies
    
    # Load default configuration
    load_config
    
    # Determine execution mode
    if [[ "${INTERACTIVE}" == false ]]; then
        # Non-interactive mode - validate required arguments
        if [[ -z "${COMMIT_MSG}" ]] || [[ -z "${GITHUB_URL}" ]]; then
            print_error "Non-interactive mode requires -m and -u options"
            exit "${E_ERROR}"
        fi
        
        # Run full workflow
        full_workflow
    else
        # Interactive mode - show menu
        local action
        
        while true; do
            run_interactive_menu
            action=$?
            
            case ${action} in
                1) full_workflow ;;
                2) init_git_repo ;;
                3) manage_gitignore ;;
                4) stage_files ;;
                5) 
                    get_commit_message
                    create_commit
                    ;;
                6)
                    get_github_url
                    configure_remote
                    setup_branch
                    push_to_remote
                    ;;
                7) show_git_status ;;
                8) show_help ;;
                9) 
                    print_message "${GREEN}" "👋 Goodbye!"
                    exit "${E_SUCCESS}"
                    ;;
            esac
            
            echo ""
            if ! confirm_action "Return to main menu?" "y"; then
                break
            fi
        done
    fi
    
    # Offer to save configuration
    if [[ "${INTERACTIVE}" == true ]]; then
        save_config
    fi
    
    print_message "${GREEN}" "✅ Script completed successfully!"
    exit "${E_SUCCESS}"
}

#===============================================================================
# SECTION 9: SCRIPT EXECUTION
# Purpose: Entry point guard (RHCSA: Best practices)
#===============================================================================

# Only run main if script is executed, not sourced (RHCSA: Script sourcing)
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi

#===============================================================================
# END OF SCRIPT
#===============================================================================
