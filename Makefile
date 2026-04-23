# Simple build for TerminalClone (C++17, std::filesystem)
CXX      := g++
CXXFLAGS := -std=c++17 -Wall -Wextra -O2
LDFLAGS  :=
# Some GCC setups need explicit filesystem library:
# LDFLAGS += -lstdc++fs

SOURCES := main.cpp Terminal.cpp Parser.cpp Executor.cpp
OBJECTS := $(SOURCES:.cpp=.o)
TARGET  := terminal

.PHONY: all clean

all: $(TARGET)

$(TARGET): $(OBJECTS)
	$(CXX) $(CXXFLAGS) -o $@ $^ $(LDFLAGS)

%.o: %.cpp
	$(CXX) $(CXXFLAGS) -c $< -o $@

clean:
	rm -f $(OBJECTS) $(TARGET)
