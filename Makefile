# Makefile for HassDiscovery Library Testing (Linux/WSL/GitHub Actions only)
# Uses Unity framework and Valgrind for memory checking

# Compiler settings
CC = g++
CPPFLAGS = -DHAD_PAYLOADSIZE=16
CFLAGS = -Wall -Wextra -Wpedantic -std=c++11 -ggdb3 -fno-rtti
CFLAGS += -Isrc -Itest/unity/src -Isrc/ArduinoJson
LDFLAGS = -lm

# Directories
SRC_DIR = src
TEST_DIR = test
BUILD_DIR = build
UNITY_DIR = test/unity

# Source files to compile
SOURCES = $(wildcard $(SRC_DIR)/components/*.cpp)
TEST_DIRS = $(wildcard $(TEST_DIR)/test_*/)
TEST_NAMES = $(patsubst $(TEST_DIR)/test_%/,%,$(TEST_DIRS))
TEST_SOURCES = $(foreach name,$(TEST_NAMES),$(TEST_DIR)/test_$(name)/test_$(name).cpp)
UNITY_SOURCES = $(UNITY_DIR)/src/unity.c

# Object files
OBJECTS = $(patsubst %.cpp,$(BUILD_DIR)/%.o,$(SOURCES))
UNITY_OBJECTS = $(patsubst %.c,$(BUILD_DIR)/%.o,$(UNITY_SOURCES))

# Test executables
TEST_EXECS = $(patsubst %,$(BUILD_DIR)/test_%,$(TEST_NAMES))

# Valgrind settings
VALGRIND = valgrind
VALGRIND_FLAGS = --leak-check=full \
                 --show-leak-kinds=all \
                 --track-origins=yes \
                 --error-exitcode=1 \
                 --log-file=$(BUILD_DIR)/valgrind_%p.log

# Static analysis
CPPCHECK = cppcheck
CPPCHECK_FLAGS = --enable=all --std=c++11 --template=gcc \
                 --suppress=missingIncludeSystem \
								 --check-level=exhaustive \
                 --config-exclude=$(SRC_DIR)/ArduinoJson \
                 --suppress=*:$(SRC_DIR)/ArduinoJson/* \
                 --inline-suppr --enable=warning --enable=style --enable=performance \
                 --suppress=unusedFunction --suppress=preprocessorErrorDirective
CPPCHECK_INCLUDES = -I$(SRC_DIR) -I$(SRC_DIR)/ArduinoJson
CPPCHECK_EXCLUDES = -i $(SRC_DIR)/ArduinoJson -i $(UNITY_DIR)
CPPCHECK_FILE_FILTER = --file-filter=$(SRC_DIR)/components/\*.cpp --file-filter=$(SRC_DIR)/\*.h --file-filter=$(SRC_DIR)/components/\*.h
HEADERS = $(wildcard $(SRC_DIR)/*.h) $(wildcard $(SRC_DIR)/components/*.h)
CPPCHECK_FILES = $(SOURCES) $(HEADERS)

# Phony targets
.PHONY: all test clean help valgrind-test cppcheck debug

# Debug target
debug:
	@echo "TEST_DIRS: $(TEST_DIRS)"
	@echo "TEST_NAMES: $(TEST_NAMES)"
	@echo "TEST_EXECS: $(TEST_EXECS)"

# Default target
all: $(TEST_EXECS)

# Create build directory
$(BUILD_DIR):
	mkdir -p $(BUILD_DIR)
	mkdir -p $(BUILD_DIR)/$(SRC_DIR)/components
	mkdir -p $(BUILD_DIR)/$(UNITY_DIR)/src

# Compile source files
$(BUILD_DIR)/$(SRC_DIR)/components/%.o: $(SRC_DIR)/components/%.cpp | $(BUILD_DIR)
	$(CC) $(CPPFLAGS) $(CFLAGS) -c $< -o $@

# Compile Unity framework
$(BUILD_DIR)/$(UNITY_DIR)/src/%.o: $(UNITY_DIR)/src/%.c | $(BUILD_DIR)
	$(CC) $(CPPFLAGS) $(CFLAGS) -c $< -o $@

# Link test executables (generate explicit rules for each test)
define link_test_rule
$(BUILD_DIR)/test_$(1): $(TEST_DIR)/test_$(1)/test_$(1).cpp $(OBJECTS) $(UNITY_OBJECTS) | $(BUILD_DIR)
	$$(CC) $$(CPPFLAGS) $$(CFLAGS) $$< $$(OBJECTS) $$(UNITY_OBJECTS) $$(LDFLAGS) -o $$@
endef

$(foreach test,$(TEST_NAMES),$(eval $(call link_test_rule,$(test))))

# Run tests without Valgrind
# Use a low initial payload buffer size to exercise the reallocation path.
test: $(TEST_EXECS)
	@echo "Running tests..."
	@for test in $(TEST_EXECS); do \
		echo ""; \
		echo "========================================"; \
		echo "Running: $$test"; \
		echo "========================================"; \
		$$test; \
	done

# Run tests with Valgrind
valgrind-test: $(TEST_EXECS)
	@echo "Running tests with Valgrind..."
	@for test in $(TEST_EXECS); do \
		echo ""; \
		echo "========================================"; \
		echo "Running with Valgrind: $$test"; \
		echo "========================================"; \
		$(VALGRIND) $(VALGRIND_FLAGS) $$test; \
	done
	@echo ""
	@echo "Valgrind logs:"
	@ls -lh $(BUILD_DIR)/valgrind_*.log 2>/dev/null || echo "No valgrind logs found"

# Run static analysis with cppcheck
cppcheck:
	@echo "Running cppcheck..."
	@$(CPPCHECK) $(CPPCHECK_FLAGS) $(CPPCHECK_INCLUDES) $(CPPCHECK_EXCLUDES) $(CPPCHECK_FILE_FILTER) $(CPPCHECK_FILES)

# Clean build artifacts
clean:
	rm -rf $(BUILD_DIR)

# Help target
help:
	@echo "HassDiscovery Test Makefile (Linux/WSL/GitHub Actions only)"
	@echo ""
	@echo "Usage:"
	@echo "  make              - Build all test executables"
	@echo "  make test         - Build and run tests"
	@echo "  make valgrind-test - Build and run tests with Valgrind memory checking"
	@echo "  make cppcheck     - Run static analysis with cppcheck"
	@echo "  make clean        - Remove all build artifacts"
	@echo "  make help         - Show this help message"
	@echo ""
	@echo "Requirements:"
	@echo "  - g++ compiler (C++11 support)"
	@echo "  - Unity framework (run './setup_test.sh' first)"
	@echo "  - Valgrind (for memory checking)"
	@echo "  - Cppcheck (for static analysis)"
	@echo ""
	@echo "Setup Instructions:"
	@echo "  1. chmod +x setup_test.sh"
	@echo "  2. ./setup_test.sh"
	@echo "  3. make valgrind-test"
