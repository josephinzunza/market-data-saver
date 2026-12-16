#!/usr/bin/env bash

# Default values
BUILD_MODE="debug"

# Read command line arguments
while [[ $# -gt 0 ]]; do
  case "$1" in
    -c|--configure)
		BUILD_MODE="${2,,}"
		shift 2 # Move past argument
		if [[ "$BUILD_MODE" != @(debug|release|debwithrelinfo) ]]; then
		    echo "Error: Invalid mode '$BUILD_MODE'. Expected Debug, Release, or DebWithRelInfo." >&2
			exit 1
		fi
		;;
    -h|--help)
		echo "Usage: $0 [-c|--configure <build_mode>]"
		exit 0
		;;
    -*|--*)
		echo "Unknown option: $1" >&2 # Send to standard error
		exit 1
		;;
  esac
done

set -e #Terminate if any part of the script finds an error

if [[ "$OSTYPE" == "msys" || "$OSTYPE" == "cygwin" ]]; then
  PRESET="windows-$BUILD_MODE"

# Check if Microsoft's C++ compiler is found and discard any output and errors
  if ! command -v cl.exe &> /dev/null; then
	# vswhere.exe locates Visual Studio 2017 and newer installations on Windows for build, deployment, and automation scripts
    VSWHERE="/c/Program Files (x86)/Microsoft Visual Studio/Installer/vswhere.exe"
	# Use vswhere.exe to locate he latest Visual Studio product that include the MSVC C++ build tools. Get their installation path
	# and remove all the carriage returns at the end
    VSPATH=$("$VSWHERE" -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath | tr -d '\r')
    # Read key value pairs separated by the first ocurrence of a '=' symbol
	while IFS='=' read -r key value; do
	  # Remove the carriage return from the value
      value="${value%$'\r'}"
      case "$key" in
		# Find the key that is 'PATH=', convert it to a Unix path and prepend it to the $PATH environment variable
        PATH) export PATH="$(cygpath -u -p "$value"):$PATH" ;;
		# All these other keys will be exported as environment variables (last only during the current shell session)
        INCLUDE|LIB|LIBPATH|WindowsSdkDir|VCToolsInstallDir) export "$key=$value" ;;
      esac
	# Launches cmd.exe that will close when done. vcvars64.bat is run (a script that configures command-line environment variables)
	# and silences the startup banner and status messages (> nul)
	# Once vcvars64.bat succeeds, set dumps every active environment variable in KEY=VALUE format to standard output
    # cd into the folder first to avoid errors when passing the path directly to cmd
	done < <(cd "$VSPATH/VC/Auxiliary/Build" && cmd.exe //c "vcvars64.bat > nul && set")
  fi
else
  PRESET="linux-$BUILD_MODE"
fi

cmake --preset "$PRESET"
cmake --build --preset "$PRESET"