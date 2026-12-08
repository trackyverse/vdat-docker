VDAT_DIR="$HOME/vdat"
mkdir -p "$VDAT_DIR"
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

  elif [[ $1 == "inspect" ]]; then
    # BASENAME=$(basename "$2")
    # ABS_PATH="$(cd "$(dirname "$2")" && pwd)/$BASENAME"
    # THINGS_TO_MOUNT="$THINGS_TO_MOUNT -v $ABS_PATH:/VDAT/$BASENAME"
    INPUT_FILE="$2"
    INPUT_DIR=$(dirname "$INPUT_FILE")
    BASENAME=$(basename "$INPUT_FILE")
    THINGS_TO_MOUNT="-v \"$INPUT_DIR\":/vdat/input"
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