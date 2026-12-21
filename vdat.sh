#!/usr/bin/env bash
set -euo pipefail

##### Set up necessary directories and variables #####
# Set the directory where vdat.exe is/will be stored. Default is $HOME/vdat.
VDAT_DIR="${VDAT_DIR:-$HOME/vdat}"
mkdir -p "$VDAT_DIR"

# vdat-docker image name. Default is untagged name from the registry
VDAT_DOCKER="${VDAT_DOCKER:-ghcr.io/trackyverse/vdat}"

# we need to ID host arch to get the correct build
HOST_ARCH=$(uname -m)
# Default docker platform option empty
DOCKER_PLATFORM=""

# If host is arm64 (Macs: M1, etc.), force amd64 since vdat is x86-64
if [ "$HOST_ARCH" = "aarch64" ] || [ "$HOST_ARCH" = "arm64" ]; then
  DOCKER_PLATFORM="--platform linux/amd64"
fi
#####

##### Extract vdat.exe from the Fathom Connect installer if an MSI is provided #####
if [[ -n ${1:-} && -e ${1:-} && ${1:-} =~ .*\.msi$ ]]; then
  echo "Extracting $1"

  # Get the full .msi path
  MSI_PATH="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"

  # Pull out vdat.exe from the Fathom Connect installer
  ## --rm -> remove container after run
  ## -v _> mount the .msi file to /tmp/fathom_connect.msi in container
  ## -v -> mount the ~/vdat directory to /VDAT in container
  ## $VDAT_DOCKER -c -> run the following commands in a shell
  ##    within the container
  ## msiextract fathom_connect.msi > /dev/null -> extract the .msi file and 
  ##    suppress output
  ## mv Innovasea/Fathom\ Connect/vdat.exe /VDAT/vdat.exe -> move the extracted
  ##    vdat.exe file to the mounted ~/vdat directory

  docker run --rm $DOCKER_PLATFORM \
    -v $MSI_PATH:/tmp/fathom_connect.msi \
    -v $VDAT_DIR:/VDAT \
    -w /tmp \
    "$VDAT_DOCKER" sh -c \
      "msiextract /tmp/fathom_connect.msi > /dev/null && \
      mv Innovasea/Fathom\ Connect/vdat.exe /VDAT/vdat.exe"

  echo "vdat.exe extracted to $VDAT_DIR/vdat.exe"
#####



##### If the first argument is not an MSI, run vdat.exe with Wine #####
else
  # get the full path of vdat  
  VDAT_FULL_PATH="$(cd "$VDAT_DIR" && pwd)/vdat.exe"

  # error if vdat is missing at full the path
  if [[ ! -f "$VDAT_FULL_PATH" ]]; then
    echo "ERROR: vdat.exe is missing at '$VDAT_FULL_PATH'"
    exit 1
  fi

  echo "Using: $VDAT_FULL_PATH"

  # Run vdat.exe with Wine in the container 
  ## Parse arguments for files, mount and add the container path if found
  DATA_DIR="$PWD"
  args=( "$@" ) # make an arguments variable, since no matter what, we want to pass all arguments thru.
  D_ARGS=( )
  OUTPUT_DIR=""

  # quote argument so when file path has spaces it stays intact 
  for a in "${args[@]}"; do
    case "$a" in
      --output=*)
        # separate output folder requested - set up an output mountpoint
      # this is the parent mountpoint, use in docker mount command
      OUT_FOLDER=${a#*=}
      # dirname here creates the wierd double folder issue /some/path/out this gives /some/path//some/path/out
      # we need to remove dirname from this and make the out folder prior to giving it it 
      # we have grabbed the path when we create out_folder but it still doesn't exist for 
      # the purposes of the container 
       
      mkdir -p "${OUT_FOLDER}"
      # then make the out director using the outfolder but remove dirname this is the host side of the /output mount
      OUTPUT_DIR="$(cd "$(${OUT_FOLDER})" && pwd -P)"
 
      # OUTPUT_DIR="$(cd "$(dirname ${OUT_FOLDER})" && pwd -P)/${OUT_FOLDER}"
      D_ARGS+=('--output=/output') # give this path to the containerized exe
      ;;
      *) 
      # in all other cases
      # we want to handle the undecorated 'target' argument
      if [[ -f "$a" ]]; then
        # the argument is a file.
        DATA_DIR="$(cd "$(dirname "$a")" && pwd -P)"
        # set the arg to the basename of the file
        a="$(basename "$a")"
      elif [[ -d "$a" ]]; then
        # the argument is a folder - does this change anything about the call?
        DATA_DIR="$(cd "$(dirname "$a")" && pwd -P)"
        a="/data/"
      fi
      # otherwise, pass the argument unchanged
      D_ARGS+=("$a")
      ;;
    esac
    
  done

  ## Run container. Use ${D_ARGS[@]+"${D_ARGS[@]}"} to make sure empty arguments pass to vdat  
  ## BH: we can replace the """ which builds one long string with () which creates an array we 
  ## we can add on to. so the first is the base docker command which is run docker with the 
  ## the correct platform then mount volume to the directory of vdata to /vdat_exe to the container 
  ## the mount the directory data_dir which is the file being pased to /data in the container 
  ## then if output_dir is suppliekd add to the docker cmd using += the output_dir which mounting 
  ## a volume to /output. Last but not least we give docker cmd the  working directory (-w /data), 
  ## then the the Docker image to run and call vdat.exe with wine supplied with the args 
  ## we then can call docker cmd to eval 


  docker_cmd=(docker run --rm ${DOCKER_PLATFORM}
  -v "${VDAT_DIR}":/vdat_exe
  -v "${DATA_DIR}":/data)

if [[ -n "${OUTPUT_DIR}" ]]; then
  docker_cmd+=(-v "${OUTPUT_DIR}":/output)
fi

docker_cmd+=(-w /data "${VDAT_DOCKER}"
  wine /vdat_exe/vdat.exe ${D_ARGS[@]+"${D_ARGS[@]}"})

"${docker_cmd[@]}"

fi
####