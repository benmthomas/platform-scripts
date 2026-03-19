#!/bin/bash

# Infrastructure as Code State Remove Script
# This script removes specified resources from Terraform/OpenTofu/Terragrunt state
# Usage: ./terraform_state_rm.sh [states_file|tool] [tool]
#   Examples:
#     ./terraform_state_rm.sh                    # Uses states_to_remove.txt with auto-detect
#     ./terraform_state_rm.sh terraform          # Uses states_to_remove.txt with terraform
#     ./terraform_state_rm.sh myfile.txt         # Uses myfile.txt with auto-detect
#     ./terraform_state_rm.sh myfile.txt tofu    # Uses myfile.txt with tofu

set -e  # Exit on error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Parse arguments - support flexible ordering
# Usage patterns:
#   ./script.sh                           -> states_to_remove.txt, auto
#   ./script.sh myfile.txt                -> myfile.txt, auto
#   ./script.sh terraform                 -> states_to_remove.txt, terraform
#   ./script.sh myfile.txt terraform      -> myfile.txt, terraform

VALID_TOOLS="terraform|tofu|terragrunt|auto"

if [[ "$1" =~ ^($VALID_TOOLS)$ ]]; then
    # First arg is a tool name
    STATES_FILE="states_to_remove.txt"
    TOOL_CHOICE="$1"
else
    # First arg is states file (or empty)
    STATES_FILE="${1:-states_to_remove.txt}"
    TOOL_CHOICE="${2:-auto}"
fi

# Function to detect available tool
detect_tool() {
    if [ "$TOOL_CHOICE" != "auto" ]; then
        case "$TOOL_CHOICE" in
            terraform|tofu|terragrunt)
                if command -v "$TOOL_CHOICE" &> /dev/null; then
                    echo "$TOOL_CHOICE"
                    return 0
                else
                    echo -e "${RED}Error: '$TOOL_CHOICE' not found in PATH${NC}" >&2
                    exit 1
                fi
                ;;
            *)
                echo -e "${RED}Error: Invalid tool '$TOOL_CHOICE'. Must be: terraform, tofu, terragrunt, or auto${NC}" >&2
                exit 1
                ;;
        esac
    fi
    
    # Auto-detect in priority order: terragrunt > tofu > terraform
    if command -v terragrunt &> /dev/null; then
        echo "terragrunt"
    elif command -v tofu &> /dev/null; then
        echo "tofu"
    elif command -v terraform &> /dev/null; then
        echo "terraform"
    else
        echo -e "${RED}Error: No compatible tool found (terraform, tofu, or terragrunt)${NC}" >&2
        exit 1
    fi
}

# Detect which tool to use
TOOL=$(detect_tool)
echo -e "${BLUE}Using tool: $TOOL${NC}\n"

if [ ! -f "$STATES_FILE" ]; then
    echo -e "${RED}Error: States file '$STATES_FILE' not found${NC}"
    echo "Usage: $0 [states_file|tool] [tool]"
    echo "  Examples:"
    echo "    $0                    # Uses states_to_remove.txt with auto-detect"
    echo "    $0 terraform          # Uses states_to_remove.txt with terraform"
    echo "    $0 myfile.txt         # Uses myfile.txt with auto-detect"
    echo "    $0 myfile.txt tofu    # Uses myfile.txt with tofu"
    exit 1
fi

# Confirm before proceeding
echo -e "${YELLOW}This will remove the following states from $TOOL:${NC}"
cat "$STATES_FILE"
echo ""
read -p "Do you want to proceed? (yes/no): " confirm

if [ "$confirm" != "yes" ]; then
    echo -e "${RED}Operation cancelled${NC}"
    exit 0
fi

# Create backup of state file (optional but recommended)
echo -e "${YELLOW}Creating state backup...${NC}"
$TOOL state pull > "state.backup.$(date +%Y%m%d_%H%M%S)"
echo -e "${GREEN}Backup created${NC}"

# Counter for tracking
total=0
success=0
failed=0

# Read each line and remove from state
# The || [[ -n "$state_address" ]] handles the case where the last line doesn't end with a newline
while IFS= read -r state_address || [[ -n "$state_address" ]]; do
    # Skip empty lines and comments
    [[ -z "$state_address" || "$state_address" =~ ^# ]] && continue
    
    total=$((total + 1))
    echo -e "\n${YELLOW}[$total] Removing: $state_address${NC}"
    
    if $TOOL state rm "$state_address" 2>&1; then
        echo -e "${GREEN}✓ Successfully removed${NC}"
        success=$((success + 1))
    else
        echo -e "${RED}✗ Failed to remove${NC}"
        failed=$((failed + 1))
    fi
done < "$STATES_FILE"

# Summary
echo -e "\n${YELLOW}==================== SUMMARY ====================${NC}"
echo -e "Total states processed: $total"
echo -e "${GREEN}Successfully removed: $success${NC}"
echo -e "${RED}Failed: $failed${NC}"
echo -e "${YELLOW}=================================================${NC}"

if [ $failed -eq 0 ]; then
    echo -e "${GREEN}All states removed successfully!${NC}"
    exit 0
else
    echo -e "${RED}Some states failed to remove. Check the output above.${NC}"
    exit 1
fi
