#!/usr/bin/env bash
set -euo pipefail
VDAT_DIR="$HOME/vdat"


if [[ ! -d "$VDAT_DIR" ]]; then
  mkdir -p "$VDAT_DIR"
fi

if [[ -e $1 && $1 =~ .*\.msi$ ]]; then
  echo "Extracting $1"

  # create a temporary directory and delete on exit
  VDAT_TEMP_DIR=$(mktemp -d)
  trap 'rm -rf "$VDAT_TEMP_DIR"' EXIT


  # copy the Fathom Connect installer to the temp directory
  cp $1 $VDAT_TEMP_DIR/fathom_connect.msi

  # Pull out vdat.exe from the Fathom Connect installer
  ## --rm -> remove container after run
  ## -v -> mount temporary directory to /VDAT in container
  ## ghcr.io/trackyverse/vdat sh -c -> run the following commands in a shell
  ##    within the container
  ## msiextract fathom_connect.msi > /dev/null -> extract the .msi file and 
  ##    suppress output
  ## mv Innovasea/Fathom\ Connect/vdat.exe /VDAT/vdat.exe -> move the extracted
  ##    vdat.exe file to the mounted directory

  docker run --rm \
    -v $VDAT_TEMP_DIR:/VDAT \
    ghcr.io/trackyverse/vdat sh -c \
      "msiextract fathom_connect.msi > /dev/null; \
      mv Innovasea/Fathom\ Connect/vdat.exe /VDAT/vdat.exe;
      rm -rf Innovasea"

# Copy vdat.exe to the vdat directory
  cp "$VDAT_TEMP_DIR/vdat.exe" "$VDAT_DIR/"
  echo "vdat.exe copied to $VDAT_DIR"
  
  # cp $VDAT_TEMP_DIR/vdat.exe .

  # clean up temporary directory
  rm -rf $VDAT_TEMP_DIR

  # echo "vdat.exe extracted to $PWD"

# If the first argument is not an MSI, run vdat.exe with Wine 
else


  # Check that vdat.exe exists in the package directory
  if [[ ! -e "$VDAT_DIR/vdat.exe" ]]; then
    echo "vdat.exe not found in directory: $VDAT_DIR"
    exit 1
  fi


  # VDAT_FULL_PATH="$USER_LIB/vdat.exe"
  # TMP_VDAT="$HOME/VDAT" 
  # mkdir -p "$TMP_VDAT" 
  # cp "$VDAT_FULL_PATH" "$TMP_VDAT/" 

  VDAT_FULL_PATH="$(cd "$VDAT_DIR" && pwd)/vdat.exe"
  # TMP_VDAT="$HOME/VDAT" 
  # mkdir -p "$TMP_VDAT" 
  # cp "$VDAT_FULL_PATH" "$TMP_VDAT/" 
  # Expand the full path of the vdat.exe file
if [[ ! -f "$VDAT_FULL_PATH" ]]; then
  echo "ERROR: vdat.exe is missing at '$VDAT_FULL_PATH'"
  exit 1
fi
   # we need to ID host arch to get the correct build
  HOST_ARCH=$(uname -m)
  # Default docker platform option empty
  DOCKER_PLATFORM=""

  # If host is arm64 (M1, etc. Macs), force amd64 since vdat is x86-64
  if [ "$HOST_ARCH" = "aarch64" ] || [ "$HOST_ARCH" = "arm64" ]; then
    DOCKER_PLATFORM="--platform linux/amd64"
  fi

  # Run vdat.exe with Wine in the container
  docker run --rm $DOCKER_PLATFORM \
    -e WINEDEBUG=-all \
    -v "$VDAT_DIR":/VDAT \
    -v "$PWD":/data -w /data \
    ghcr.io/trackyverse/vdat \
    wine /VDAT/vdat.exe "$@"
fi