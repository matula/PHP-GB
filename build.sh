#!/bin/bash
set -e

INPUT="${1:-game-1.php}"

echo "Compiling $INPUT..."
php compiler-1.php "$INPUT" > game-1.asm

echo "Assembling..."
rgbasm -o main.o main.asm
rgblink -o game.gb main.o
rgbfix -v -p 0xFF game.gb

echo "Build complete: game.gb"
