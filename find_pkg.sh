#!/usr/bin/env bash

PACKAGE_NAME=$1

if [ -z "$PACKAGE_NAME" ]; then
  echo "Usage: $0 <package_name>"
  exit 1
fi

PACKAGE_PATH=$(Rscript -e "cat(find.package('$PACKAGE_NAME', quiet=TRUE))" 2>/dev/null)

if [ -z "$PACKAGE_PATH" ]; then
  echo "Package '$PACKAGE_NAME' not found."
else
  echo "Package '$PACKAGE_NAME' is installed at: $PACKAGE_PATH"
fi