#!/usr/bin/env bash
# Test runner script for aichat.vim

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${YELLOW}Running aichat.vim tests...${NC}"
echo ""

# Check if Themis is installed
if [ ! -d "tests/vendor/vim-themis" ]; then
    echo -e "${RED}Error: Themis is not installed.${NC}"
    echo "Please run: git clone --depth 1 https://github.com/thinca/vim-themis.git tests/vendor/vim-themis"
    exit 1
fi

# Run all tests
if tests/vendor/vim-themis/bin/themis --runtimepath . tests/*.vim; then
    echo ""
    echo -e "${GREEN}✓ All tests passed!${NC}"
    exit 0
else
    echo ""
    echo -e "${RED}✗ Some tests failed.${NC}"
    exit 1
fi
