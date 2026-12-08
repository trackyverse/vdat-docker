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
  # Base command to run vdat.exe with Wine
  # ${*:1} grabs all arguments passed to the script
  VDAT_CMD="MVK_CONFIG_LOG_LEVEL=0 WINEDEBUG=-all wine \"$VDAT_FULL_PATH\" ${@:1}"
  # Debug:${@:1}
  # ${*:1}
  echo "Using: $VDAT_FULL_PATH"
  # Execute
  THINGS_TO_MOUNT=""
  # This is overly strict and needs to be updated to allow for more options
  #   Right now it doesnt allow for multiple convert options
  # If vdat convert is being run and the 3rd argument is a .vdat or .vrl file, then
  #   build the docker command to mount the input file and output directory
  #   So, it assumes something like:
  #     ./vdat.sh convert --format=<format> <input.vdat>
  
  if [[ $1 == "convert" && $3 =~ .*\.v(dat|rl)$ ]]; then
    # If converting, we need to mount the input file to send it to the container
    #   AND mount an output directory to get the output files from the container
    BASENAME=$(basename "$3")
    ABS_PATH="$(cd "$(dirname "$3")" && pwd)/$BASENAME"
    THINGS_TO_MOUNT="$THINGS_TO_MOUNT -v \"$ABS_PATH\":/VDAT/$BASENAME"

    
    if [[ $2 == "--format=csv.fathom" ]]; then
      # Move the output CSV file to the mounted output directory and set permissions
      VDAT_CMD+="mv ${3%.*}.csv /VDAT/vdat_out; chmod -R 666 /VDAT/vdat_out"
    else
      # Move the output folder to the mounted output directory and set permissions
      VDAT_CMD+="mv ${3%.*}.csv-fathom-split /VDAT/vdat_out; chmod -R 666 /VDAT/vdat_out"
    fi
    elif [[ $1 == "inspect" ]]; then
    # BASENAME=$(basename "$2")
    # ABS_PATH="$(cd "$(dirname "$2")" && pwd)/$BASENAME"
    # THINGS_TO_MOUNT="$THINGS_TO_MOUNT -v $ABS_PATH:/VDAT/$BASENAME"
    INPUT_FILE="$2"
    TMP_DIR="$HOME/vdat/tmp"
    mkdir -p "$TMP_DIR"
    cp "$INPUT_FILE" "$TMP_DIR/"
    BASENAME=$(basename "$INPUT_FILE")
    THINGS_TO_MOUNT="-v $TMP_DIR:/vdat/input"
    VDAT_CMD="$VDAT_CMD /vdat/input/$BASENAME"
    
    fi

    #  eval "$VDAT_CMD" 
  
  # we need to ID host arch to get the correct build 
  HOST_ARCH=$(uname -m)
  # Default docker platform option empty
  DOCKER_PLATFORM=""
  
  # If host is arm64 (M1, ect MACs), force amd64 for vdat since vdat is 86-64
  if [ "$HOST_ARCH" = "aarch64" ] || [ "$HOST_ARCH" = "arm64" ]; then
  DOCKER_PLATFORM="--platform linux/amd64"
fi

  # Run the vdat.exe command in the container with wine
  #   --rm -> remove container after run
  #   -v ${VDAT_FULL_PATH}:/VDAT/vdat.exe -> mount vdat.exe to the container
  #   $THINGS_TO_MOUNT -> mount any input/output files or directories if needed
  #   ghcr.io/trackyverse/vdat sh -c "$VDAT_CMD" -> run the vdat command in a shell
  #      within the container
  # add in docker platform 
    docker run --rm \
    $DOCKER_PLATFORM \
       -v "$(dirname "$VDAT_FULL_PATH")":/VDAT \
      $THINGS_TO_MOUNT \
      ghcr.io/trackyverse/vdat 
      sh -c "$VDAT_CMD"
fi