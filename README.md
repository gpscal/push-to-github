# 🚀 Push to GitHub - Enhanced Bash Script

> **A comprehensive Git workflow automation script designed for RHCSA EX200 exam preparation**

This script demonstrates extensive use of Bash programming features while providing a practical tool for automating Git operations. Every feature is documented with its relevance to the RHCSA exam.

---

## 📋 Table of Contents

- [Overview](#-overview)
- [Features](#-features)
- [Installation](#-installation)
- [Usage](#-usage)
- [RHCSA Bash Features Reference](#-rhcsa-bash-features-reference)
  - [Variables and Constants](#1-variables-and-constants)
  - [Arrays](#2-arrays)
  - [Functions](#3-functions)
  - [Conditional Statements](#4-conditional-statements)
  - [Loops](#5-loops)
  - [Input/Output](#6-inputoutput)
  - [String Manipulation](#7-string-manipulation)
  - [Arithmetic Operations](#8-arithmetic-operations)
  - [Command Substitution](#9-command-substitution)
  - [Exit Codes and Error Handling](#10-exit-codes-and-error-handling)
  - [Signal Handling (trap)](#11-signal-handling-trap)
  - [Argument Parsing (getopts)](#12-argument-parsing-getopts)
  - [File Test Operators](#13-file-test-operators)
  - [Here Documents](#14-here-documents)
  - [Select Menus](#15-select-menus)
- [Script Structure](#-script-structure)
- [Exit Codes](#-exit-codes)
- [Examples](#-examples)
- [Troubleshooting](#-troubleshooting)

---

## 🎯 Overview

This script automates the process of:
1. Initializing a Git repository
2. Managing `.gitignore` files
3. Staging and committing files
4. Configuring remote repositories
5. Pushing to GitHub

While performing these tasks, it showcases **every major Bash scripting concept** tested in the RHCSA EX200 exam.

---

## ✨ Features

| Feature | Description |
|---------|-------------|
| 🎨 **Colored Output** | ANSI escape codes for visual feedback |
| 📋 **Interactive Menus** | Select-based menu system |
| 🔧 **Command-line Options** | Full getopts argument parsing |
| 🔄 **Retry Logic** | Automatic retry on push failures |
| 📝 **Logging** | Comprehensive logging to file |
| 🧹 **Cleanup Handlers** | Automatic cleanup on exit/interrupt |
| ✅ **Input Validation** | URL and message validation |
| 🏃 **Dry Run Mode** | Test without making changes |
| ⚙️ **Configuration Files** | Save/load default settings |

---

## 📥 Installation

```bash
# Clone the repository
git clone https://github.com/yourusername/push-github-script.git

# Navigate to directory
cd push-github-script

# Make script executable
chmod +x push-to-github.sh

# Run the script
./push-to-github.sh
```

---

## 🔧 Usage

### Interactive Mode (Default)
```bash
./push-to-github.sh
```

### With Command-line Options
```bash
# Show help
./push-to-github.sh -h

# Show version
./push-to-github.sh -v

# Full workflow with message and URL
./push-to-github.sh -m "Initial commit" -u "git@github.com:user/repo.git"

# Specify branch
./push-to-github.sh -b develop -m "Feature" -u URL

# Add ignore patterns
./push-to-github.sh -i "*.log" -i "node_modules/" -m "Add project"

# Dry run (preview only)
./push-to-github.sh --dry-run -m "Test"

# Non-interactive mode
./push-to-github.sh -n -m "Auto commit" -u URL

# Verbose output
./push-to-github.sh -V -m "Debug mode"
```

### Options Reference

| Option | Long Form | Description |
|--------|-----------|-------------|
| `-h` | `--help` | Show help message |
| `-v` | `--version` | Show version |
| `-V` | `--verbose` | Enable verbose output |
| `-d` | `--dry-run` | Preview without executing |
| `-b BRANCH` | | Specify branch name |
| `-m MESSAGE` | | Commit message |
| `-u URL` | | GitHub repository URL |
| `-i PATTERN` | | Add .gitignore pattern |
| `-c CONFIG` | | Use custom config file |
| `-n` | `--non-interactive` | Run without prompts |

---

## 📚 RHCSA Bash Features Reference

### 1. Variables and Constants

#### Location in Script: Lines 30-75

**Concepts Demonstrated:**
- `readonly` variables (constants)
- Variable declaration with `declare`
- Global vs local scope
- Variable expansion

```bash
# Readonly constants - cannot be modified
readonly VERSION="2.0"
readonly SCRIPT_NAME=$(basename "$0")
readonly DEFAULT_BRANCH="main"

# Regular variables with declare
declare -g COMMIT_MSG=""
declare -g VERBOSE=false

# Local variables inside functions
local message="${1}"
local timestamp
```

**RHCSA Exam Relevance:**
- Understanding variable scope (global vs local)
- Using `readonly` for constants
- Proper variable quoting with `"${variable}"`
- The `declare` builtin for explicit typing

---

### 2. Arrays

#### Location in Script: Lines 77-100

**Concepts Demonstrated:**
- Indexed arrays with `declare -a`
- Associative arrays with `declare -A`
- Array manipulation and iteration

```bash
# Indexed array declaration
declare -a IGNORE_PATTERNS=()
declare -a COMMON_IGNORES=(
    "node_modules/"
    ".env"
    "*.log"
)

# Associative array (key-value pairs)
declare -A GIT_STATUS_MAP=(
    ["M"]="Modified"
    ["A"]="Added"
    ["D"]="Deleted"
)

# Adding to array
IGNORE_PATTERNS+=("new_pattern")

# Array length
echo "Total: ${#IGNORE_PATTERNS[@]}"

# Iterating arrays
for item in "${COMMON_IGNORES[@]}"; do
    echo "$item"
done

# Accessing by index
echo "${COMMON_IGNORES[0]}"

# Accessing associative array
echo "${GIT_STATUS_MAP[M]}"
```

**RHCSA Exam Relevance:**
- Creating and initializing arrays
- Adding elements to arrays
- Looping through array elements
- Getting array length with `${#array[@]}`
- Associative arrays for key-value storage

---

### 3. Functions

#### Location in Script: Lines 102-700+

**Concepts Demonstrated:**
- Function definition syntax
- Local variables
- Return values
- Function parameters `$1`, `$2`, etc.

```bash
# Function definition
function_name() {
    local param1="${1}"
    local param2="${2:-default_value}"
    
    # Function body
    echo "Processing: ${param1}"
    
    # Return success/failure
    return 0
}

# Alternative syntax
print_message() {
    local color="${1}"
    local message="${2}"
    printf "%b%s%b\n" "${color}" "${message}" "${NC}"
}

# Calling functions
print_message "${GREEN}" "Success!"
```

**RHCSA Exam Relevance:**
- Function definition and calling
- Passing arguments to functions
- Using `local` for function-scoped variables
- Return statements for exit status
- Default parameter values with `${var:-default}`

---

### 4. Conditional Statements

#### Location in Script: Throughout (validate_url, confirm_action, etc.)

**Concepts Demonstrated:**
- `if/elif/else` statements
- `case` statements
- Test operators `[[ ]]`
- Compound conditions

```bash
# Basic if/else
if [[ -z "${variable}" ]]; then
    echo "Variable is empty"
elif [[ "${variable}" == "value" ]]; then
    echo "Variable equals value"
else
    echo "Other case"
fi

# Case statement
case "${option}" in
    y|yes|Y|YES)
        echo "Affirmative"
        ;;
    n|no|N|NO)
        echo "Negative"
        ;;
    *)
        echo "Unknown"
        ;;
esac

# Compound conditions
if [[ -f "${file}" ]] && [[ -r "${file}" ]]; then
    echo "File exists and is readable"
fi

# Pattern matching
if [[ "${url}" =~ ^https://github\.com ]]; then
    echo "Valid GitHub URL"
fi
```

**RHCSA Exam Relevance:**
- Proper use of `[[ ]]` vs `[ ]`
- String comparison operators (`==`, `!=`, `-z`, `-n`)
- Numeric comparison (`-eq`, `-ne`, `-lt`, `-gt`, `-le`, `-ge`)
- Pattern matching with `=~`
- Case statement for multiple conditions
- Logical operators (`&&`, `||`)

---

### 5. Loops

#### Location in Script: manage_gitignore(), stage_files(), push_to_remote()

**Concepts Demonstrated:**
- `for` loops (list, C-style, array)
- `while` loops
- `until` loops
- Loop control (`break`, `continue`)

```bash
# For loop with list
for item in one two three; do
    echo "${item}"
done

# For loop with array
for pattern in "${IGNORE_PATTERNS[@]}"; do
    echo "${pattern}"
done

# C-style for loop
for ((i=0; i<10; i++)); do
    echo "Count: ${i}"
done

# While loop
while [[ -z "${input}" ]]; do
    read -p "Enter value: " input
done

# While read loop (process lines)
while IFS= read -r line; do
    echo "Line: ${line}"
done < file.txt

# Until loop (opposite of while)
until [[ "${success}" == true ]]; do
    attempt_operation
    ((count++))
done

# Loop control
for i in {1..10}; do
    [[ ${i} -eq 5 ]] && continue  # Skip 5
    [[ ${i} -eq 8 ]] && break     # Stop at 8
    echo "${i}"
done
```

**RHCSA Exam Relevance:**
- Different loop constructs and when to use them
- Iterating over arrays and command output
- Reading files line by line
- Using `break` and `continue`
- Infinite loops with conditions

---

### 6. Input/Output

#### Location in Script: confirm_action(), get_commit_message(), logging functions

**Concepts Demonstrated:**
- `read` command options
- Output redirection
- Pipes
- stdout/stderr handling

```bash
# Read with prompt
read -p "Enter name: " name

# Read with timeout
read -t 30 -p "Quick! (30s): " answer

# Silent read (passwords)
read -s -p "Password: " password

# Read into array
read -a words <<< "one two three"

# Output redirection
echo "Log entry" >> logfile.txt      # Append
echo "New content" > file.txt         # Overwrite
command 2>/dev/null                   # Discard errors
command &>/dev/null                   # Discard all output

# Redirect stderr to stdout
command 2>&1

# Redirect to stderr
echo "Error!" >&2

# Pipe output
git status | grep "modified"

# Tee (output to file and screen)
command | tee output.log
```

**RHCSA Exam Relevance:**
- Using `read` for user input
- Understanding file descriptors (0=stdin, 1=stdout, 2=stderr)
- Redirecting output to files
- Combining stdout and stderr
- Piping command output

---

### 7. String Manipulation

#### Location in Script: extract_repo_name(), validate_url()

**Concepts Demonstrated:**
- String length
- Substring extraction
- Pattern removal
- Search and replace

```bash
string="https://github.com/user/repo.git"

# String length
length=${#string}
echo "Length: ${length}"

# Substring extraction
echo "${string:0:5}"      # https
echo "${string:8}"        # github.com/user/repo.git

# Remove prefix (shortest match)
echo "${string#*/}"       # /github.com/user/repo.git

# Remove prefix (longest match)
echo "${string##*/}"      # repo.git

# Remove suffix (shortest match)
echo "${string%.git}"     # https://github.com/user/repo

# Remove suffix (longest match)
echo "${string%%/*}"      # https:

# Search and replace (first occurrence)
echo "${string/github/gitlab}"

# Search and replace (all occurrences)
echo "${string//o/0}"

# Case conversion (Bash 4+)
text="Hello World"
echo "${text,,}"          # hello world (lowercase)
echo "${text^^}"          # HELLO WORLD (uppercase)

# Default values
echo "${unset_var:-default}"     # Use default if unset
echo "${unset_var:=default}"     # Set and use default if unset
```

**RHCSA Exam Relevance:**
- Parameter expansion syntax
- Extracting parts of strings
- Pattern matching and replacement
- Working with file paths
- Default value assignments

---

### 8. Arithmetic Operations

#### Location in Script: print_step(), push_to_remote(), loops

**Concepts Demonstrated:**
- Arithmetic expansion `$(( ))`
- Arithmetic evaluation `(( ))`
- `let` command
- Increment/decrement

```bash
# Arithmetic expansion
result=$((5 + 3))
total=$((count * price))
percentage=$((current * 100 / total))

# Arithmetic evaluation (returns exit status)
((count++))           # Increment
((count--))           # Decrement
((count += 5))        # Add 5
((count *= 2))        # Multiply by 2

# In conditions
if ((count > 10)); then
    echo "Count exceeds 10"
fi

# let command
let "sum = a + b"
let "product = a * b"

# Comparison in (( ))
((a > b)) && echo "a is greater"
((a == b)) && echo "equal"

# Floating point (requires bc)
result=$(echo "scale=2; 10/3" | bc)
```

**RHCSA Exam Relevance:**
- Integer arithmetic in bash
- Increment/decrement operators
- Arithmetic comparisons
- Using external tools (bc) for floating point

---

### 9. Command Substitution

#### Location in Script: Throughout the script

**Concepts Demonstrated:**
- `$()` syntax (preferred)
- Backticks `` ` ` `` (legacy)
- Nested substitution
- Process substitution `<()`

```bash
# Command substitution with $()
current_date=$(date +"%Y-%m-%d")
file_count=$(ls -1 | wc -l)
git_branch=$(git branch --show-current)

# Nested command substitution
path=$(dirname $(readlink -f "$0"))

# In variable assignment
readonly SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)

# In conditionals
if [[ $(whoami) != "root" ]]; then
    echo "Not running as root"
fi

# Process substitution
diff <(sort file1.txt) <(sort file2.txt)

# Read from process substitution
while read -r line; do
    echo "${line}"
done < <(git status --porcelain)
```

**RHCSA Exam Relevance:**
- Capturing command output in variables
- Using command output in conditions
- Process substitution for comparing outputs
- Proper quoting with command substitution

---

### 10. Exit Codes and Error Handling

#### Location in Script: Lines 40-50, handle_error(), throughout

**Concepts Demonstrated:**
- Exit status values
- `set` options for strict mode
- Error checking patterns
- Custom exit codes

```bash
# Strict mode
set -e            # Exit on error (errexit)
set -u            # Exit on undefined variable (nounset)
set -o pipefail   # Pipe fails on first error

# Combined
set -euo pipefail

# Custom exit codes
readonly E_SUCCESS=0
readonly E_ERROR=1
readonly E_INVALID_INPUT=2

# Check exit status
if command; then
    echo "Success"
else
    echo "Failed"
fi

# Check last exit status
command
if [[ $? -ne 0 ]]; then
    echo "Command failed"
fi

# Exit with specific code
exit "${E_ERROR}"

# OR operator for error handling
command || { echo "Failed"; exit 1; }

# AND operator for conditional execution
command && echo "Success"
```

**RHCSA Exam Relevance:**
- Understanding exit codes (0=success, non-zero=failure)
- Using `$?` to check last command status
- Setting up error handling with `set`
- Proper script termination

---

### 11. Signal Handling (trap)

#### Location in Script: setup_traps(), cleanup(), handle_interrupt()

**Concepts Demonstrated:**
- Trapping signals
- Cleanup on exit
- Interrupt handling
- Error line tracking

```bash
# Trap syntax
trap 'commands' SIGNALS

# Cleanup on exit (always runs)
trap cleanup EXIT

# Handle Ctrl+C (SIGINT)
trap 'echo "Interrupted"; exit 1' SIGINT

# Handle termination (SIGTERM)
trap 'echo "Terminated"; exit 1' SIGTERM

# Track errors with line numbers
trap 'echo "Error on line $LINENO"; exit 1' ERR

# Cleanup function
cleanup() {
    rm -f /tmp/tempfile_$$
    echo "Cleanup complete"
}

# Ignore signal
trap '' SIGINT   # Ignore Ctrl+C

# Reset to default
trap - SIGINT    # Reset SIGINT handler
```

**Common Signals:**
| Signal | Number | Description |
|--------|--------|-------------|
| SIGHUP | 1 | Hangup |
| SIGINT | 2 | Interrupt (Ctrl+C) |
| SIGQUIT | 3 | Quit (Ctrl+\) |
| SIGTERM | 15 | Termination |
| EXIT | - | Script exit (bash-specific) |
| ERR | - | Command error (bash-specific) |

**RHCSA Exam Relevance:**
- Ensuring cleanup on script exit
- Graceful interrupt handling
- Understanding common signals
- Debugging with error traps

---

### 12. Argument Parsing (getopts)

#### Location in Script: parse_arguments() function

**Concepts Demonstrated:**
- `getopts` builtin
- Option processing
- Required vs optional arguments
- Shift command

```bash
# getopts syntax
while getopts ":hvb:m:u:" opt; do
    case "${opt}" in
        h)  # -h flag (no argument)
            show_help
            exit 0
            ;;
        v)  # -v flag (no argument)
            echo "Version 1.0"
            exit 0
            ;;
        b)  # -b requires argument
            BRANCH="${OPTARG}"
            ;;
        m)  # -m requires argument
            MESSAGE="${OPTARG}"
            ;;
        u)  # -u requires argument
            URL="${OPTARG}"
            ;;
        :)  # Missing argument
            echo "Option -${OPTARG} requires an argument"
            exit 1
            ;;
        \?) # Invalid option
            echo "Invalid option: -${OPTARG}"
            exit 1
            ;;
    esac
done

# Shift processed options
shift $((OPTIND - 1))

# Remaining arguments
echo "Remaining args: $@"
```

**Option String Explanation:**
- `:` at start - Silent error handling
- `h` - Simple flag (no argument)
- `b:` - Option requires argument (colon after)
- `:` case - Handle missing argument
- `\?` case - Handle invalid option

**Special Variables:**
| Variable | Description |
|----------|-------------|
| `OPTARG` | Current option's argument |
| `OPTIND` | Index of next argument to process |

**RHCSA Exam Relevance:**
- Processing command-line options
- Understanding option syntax
- Handling required arguments
- Proper error handling for invalid options

---

### 13. File Test Operators

#### Location in Script: check_dependencies(), init_git_repo(), manage_gitignore()

**Concepts Demonstrated:**
- File existence tests
- File type tests
- Permission tests
- Comparison tests

```bash
# File existence and type
[[ -e file ]]     # Exists (any type)
[[ -f file ]]     # Regular file
[[ -d dir ]]      # Directory
[[ -L link ]]     # Symbolic link
[[ -b device ]]   # Block device
[[ -c device ]]   # Character device
[[ -S socket ]]   # Socket
[[ -p pipe ]]     # Named pipe

# File properties
[[ -s file ]]     # File is not empty
[[ -r file ]]     # Readable
[[ -w file ]]     # Writable
[[ -x file ]]     # Executable

# File comparisons
[[ file1 -nt file2 ]]   # file1 newer than file2
[[ file1 -ot file2 ]]   # file1 older than file2
[[ file1 -ef file2 ]]   # Same inode (hard links)

# Practical examples
if [[ -d ".git" ]]; then
    echo "Already a git repository"
fi

if [[ -f ".gitignore" ]] && [[ -r ".gitignore" ]]; then
    cat ".gitignore"
fi

if [[ ! -x "${script}" ]]; then
    chmod +x "${script}"
fi
```

**RHCSA Exam Relevance:**
- Checking file existence before operations
- Verifying permissions
- Conditional file operations
- Script prerequisites validation

---

### 14. Here Documents

#### Location in Script: show_help(), print_banner(), show_summary()

**Concepts Demonstrated:**
- Basic here documents
- Here documents with variable expansion
- Here documents without expansion
- Here strings

```bash
# Basic here document (with variable expansion)
cat << EOF
Hello, ${USER}!
Current directory: $(pwd)
Date: $(date)
EOF

# Here document WITHOUT variable expansion (quoted delimiter)
cat << 'EOF'
Variables like ${USER} are NOT expanded
Commands like $(pwd) are NOT executed
Use this for literal text
EOF

# Here document to file
cat << EOF > config.txt
Setting1=value1
Setting2=value2
EOF

# Here document with indentation (<<-)
# Tabs are stripped (not spaces)
cat <<- EOF
	This line has a tab
	Tabs are removed from output
EOF

# Here string (single line)
grep "pattern" <<< "string to search"

# Reading from here string
read -r var <<< "value to assign"

# With command
wc -w <<< "count these words"
```

**RHCSA Exam Relevance:**
- Multi-line text handling
- Creating configuration files
- Displaying help/usage text
- Difference between `<<EOF` and `<<'EOF'`

---

### 15. Select Menus

#### Location in Script: manage_gitignore(), run_interactive_menu()

**Concepts Demonstrated:**
- `select` statement
- PS3 prompt variable
- Menu loops
- User selection handling

```bash
# Basic select menu
PS3="Choose an option: "

options=("Option 1" "Option 2" "Option 3" "Quit")

select choice in "${options[@]}"; do
    case "${choice}" in
        "Option 1")
            echo "Selected option 1"
            ;;
        "Option 2")
            echo "Selected option 2"
            ;;
        "Option 3")
            echo "Selected option 3"
            ;;
        "Quit")
            echo "Goodbye!"
            break
            ;;
        *)
            echo "Invalid option: ${REPLY}"
            ;;
    esac
done

# Using REPLY variable
select item in A B C; do
    echo "You selected item ${REPLY}: ${item}"
    break
done

# Nested in while loop for repeated menu
while true; do
    select action in "View" "Edit" "Delete" "Exit"; do
        case ${REPLY} in
            1) view_item ;;
            2) edit_item ;;
            3) delete_item ;;
            4) exit 0 ;;
        esac
        break
    done
done
```

**PS3 and REPLY:**
- `PS3` - Prompt shown before menu
- `REPLY` - Contains user's numeric input
- `choice` - Contains selected text

**RHCSA Exam Relevance:**
- Creating interactive menus
- User-friendly script interfaces
- Input validation with menus
- Loop control with select

---

## 📁 Script Structure

```
push-to-github.sh
│
├── SECTION 1: Strict Mode & Shell Options
│   └── set -euo pipefail
│
├── SECTION 2: Readonly Constants
│   ├── VERSION, SCRIPT_NAME
│   ├── Exit codes
│   └── Default values
│
├── SECTION 3: Color Variables
│   └── ANSI escape codes
│
├── SECTION 4: Global Variables
│   ├── Regular variables
│   ├── Indexed arrays
│   └── Associative arrays
│
├── SECTION 5: Function Definitions
│   ├── Output functions (print_*, log_*)
│   ├── Validation functions
│   ├── Git operation functions
│   ├── Menu functions
│   └── Utility functions
│
├── SECTION 6: Argument Parsing
│   └── getopts processing
│
├── SECTION 7: Trap Handlers
│   └── Signal setup
│
├── SECTION 8: Main Function
│   └── Program flow control
│
└── SECTION 9: Script Execution
    └── Entry point guard
```

---

## 🚪 Exit Codes

| Code | Constant | Meaning |
|------|----------|---------|
| 0 | `E_SUCCESS` | Script completed successfully |
| 1 | `E_ERROR` | General error |
| 2 | `E_NO_GIT` | Git not installed |
| 3 | `E_INVALID_URL` | Invalid GitHub URL |
| 4 | `E_PUSH_FAILED` | Push to remote failed |
| 5 | `E_USER_ABORT` | User cancelled operation |
| 6 | `E_MISSING_DEP` | Missing dependency |

---

## 💡 Examples

### Example 1: Quick Push with Message
```bash
./push-to-github.sh -m "Add new feature" -u "git@github.com:user/repo.git"
```

### Example 2: Full Interactive Session
```bash
./push-to-github.sh

# Follow the interactive menu:
# 1. Select "Full Workflow"
# 2. Choose patterns for .gitignore
# 3. Enter commit message
# 4. Provide GitHub URL
# 5. Confirm push
```

### Example 3: Dry Run to Preview
```bash
./push-to-github.sh --dry-run -m "Test commit" -u "https://github.com/user/repo.git"
```

### Example 4: Multiple .gitignore Patterns
```bash
./push-to-github.sh \
    -i "*.log" \
    -i "node_modules/" \
    -i ".env" \
    -m "Initial commit with ignores" \
    -u "git@github.com:user/project.git"
```

### Example 5: CI/CD Non-Interactive Mode
```bash
./push-to-github.sh \
    --non-interactive \
    -b main \
    -m "Automated commit from CI" \
    -u "${GITHUB_REPO_URL}"
```

---

## 🔧 Troubleshooting

### Push Fails Repeatedly
```bash
# Check SSH key
ssh -T git@github.com

# Check remote URL
git remote -v

# Try HTTPS instead of SSH
./push-to-github.sh -u "https://github.com/user/repo.git"
```

### Permission Denied
```bash
# Make script executable
chmod +x push-to-github.sh
```

### Git Not Found
```bash
# Install git on RHEL/CentOS
sudo dnf install git

# Verify installation
git --version
```

### Script Interrupted
The script automatically cleans up temporary files when interrupted (Ctrl+C). Check the log file for details:
```bash
cat git-push.log
```

---

## 📖 RHCSA Exam Tips

1. **Practice these patterns** - The exam requires writing scripts from scratch
2. **Understand quoting** - Know when to use `"`, `'`, or no quotes
3. **Master test operators** - File tests are commonly required
4. **Know loop syntax** - Be able to write for, while, and until loops
5. **Use functions** - Organize code for readability
6. **Handle errors** - Check exit codes and validate input
7. **Comment your code** - Explain what each section does

---

## 📝 License

This script is provided for educational purposes, specifically for RHCSA exam preparation.

---

## 🤝 Contributing

Feel free to enhance this script with additional Bash features or improvements!

---

**Happy Learning! Good luck on your RHCSA exam! 🎓**
