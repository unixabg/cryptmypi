#!/bin/bash
set -e


cat << EOF

###############################################################################
                               C R Y P T M Y P I
###############################################################################

EOF


############################
# Parameter helper functions
############################
# Displays help
display_help(){
    cat << EOF

Usage: $0 [OPTIONS] configuration_dir
Applies a recipe to a prebuilt image and writes it to a disk.

OPTIONS:

    -d, --device <target>       Disk to use on stage 2, or a name ending in .img
                                to create an image file
                                (overrides _BLKDEV configuration)

    --force-stage1, --rebuild   Overrides previous builds without confirmation
    --force-stage2              Writes to block device without confirmation
    --force-both-stages         Executes stage 1 and 2 without confirmation
    --skip-stage1, --no-rebuild Skips stage 1 (if a previous build exists)

    -s, --simulate              Simulate execution flow (does not call hooks)
    --options                   Display execution options
    -h, --help                  Display this help and exit
    -o,--output <file>          Redirects stdout and stderr to <file>

Examples:
    $0 --device test.img examples/chromebook_x86_uefi-basic
    Executes script using examples/chromebook_x86_uefi-basic/cryptmypi.conf
    and creates the image file test.img

    $0 --device /dev/sdX examples/chromebook_x86_uefi-basic
    The same, but overwrites the disk /dev/sdX

    $0 -o execution.log my/config/path
    Executes script using my/config/path/cryptmypi.conf
    outputting stdout and stderr to execution.log

EOF
}


_REDIRECTING=false

# Redirects output to file if output filename given
redirect_output(){
    [ -z "${_OUTPUT_TO_FILE}" ] || {
        # Alternative 1: Redirects to file
        #exec 3>&1 4>&2 >>"${_OUTPUT_TO_FILE}" 2>&1

        # Alternative 2: Redirects copy of stdout and stderr to file
        $_REDIRECTING || {
                exec > >(sed -r "s/\x1B\[([0-9]{1,3}(;[0-9]{1,2})?)?[mGK]//g" | tee -i "${_OUTPUT_TO_FILE}")
                exec 2>&1
        }

        _REDIRECTING=true
    }
}

# Restores output to stdout and stderr
restore_output(){
    [ -z "${_OUTPUT_TO_FILE}" ] || {
        # Alternative 1: Needs deactivation for interactions
        #exec 1>&3 2>&4
        #_REDIRECTING=false
        echo
    }
}


############################
# Verifying input parameters
############################
# Default input variable value
_OUTPUT_TO_FILE=""
_STAGE1_CONFIRM=true
_STAGE2_CONFIRM=true
_BLKDEV_OVERRIDE=""
_SHOW_OPTIONS=false
_SIMULATE=false
_STAGE1_REBUILD=""

# Parsing input parameters
POSITIONAL=()
while [[ $# -gt 0 ]]
do
    key="$1"

    case $key in
        -h|--help)
            display_help
            exit 0
            ;;
        -s|--simulate)
            _SIMULATE=true
            shift
            ;;
        --options)
            _SHOW_OPTIONS=true
            shift
            ;;
        -o|--output)
            _OUTPUT_TO_FILE="$2"
            shift
            shift
            ;;
        --force-stage1|--rebuild)
            _STAGE1_CONFIRM=false
            _STAGE1_REBUILD=true
            shift
            ;;
        --skip-stage1|--no-rebuild)
            _STAGE1_CONFIRM=false
            _STAGE1_REBUILD=false
            shift
            ;;
        --force-stage2)
            _STAGE2_CONFIRM=false
            shift
            ;;
        --force-both-stages)
            _STAGE1_CONFIRM=false
            _STAGE2_CONFIRM=false
            _STAGE1_REBUILD=true
            shift
            ;;
        -d|--device)
            _BLKDEV_OVERRIDE="$2"
            shift
            shift
            ;;
        *)
            POSITIONAL+=("$1")
            shift
            ;;
    esac
done
set -- "${POSITIONAL[@]}" # restore positional parameters

# Check if configuration name was provided
if [ -z "$1" ]; then
    echo "ERROR: Configuration directory was not supplied. "
    display_help
    echo "Exiting..."
    exit 1
else
    _CONFDIRNAME=$1
fi

# Display options
$_SHOW_OPTIONS && {
cat << EOF
-- OPTIONS --------------------------------------------------------------------
   - SIMULATE               = ${_SIMULATE}
   - OUTPUT FILE            = ${_OUTPUT_TO_FILE:-"none (using stdout and stderr)"}
   - CONFIRM STAGE 1        = ${_STAGE1_CONFIRM}
   - STAGE 1 REBUILD        = ${_STAGE1_REBUILD}
   - CONFIRM STAGE 2        = ${_STAGE2_CONFIRM}
   - DEVICE OVERRIDE        = ${_BLKDEV_OVERRIDE:-"none (using _BLKDEV on cryptmypi.conf)"}
   - CONFIGURATION          = ${_CONFDIRNAME}
-------------------------------------------------------------------------------
EOF
}

# Parameter/Option Variables
############################ Output stdout and stderr to file
[ -z "${_OUTPUT_TO_FILE}" ] || {
    echo "Redirecting output (stdout and stderr) to file '${_OUTPUT_TO_FILE}' ..."
    echo
    redirect_output
    echo "\$ $0 ${@} " > "${_OUTPUT_TO_FILE}"
    echo
}


# Determining script directory (absolute path resolving symlinks)
SOURCE="${BASH_SOURCE[0]}"
while [ -h "$SOURCE" ]; do
  DIR="$( cd -P "$( dirname "$SOURCE" )" >/dev/null 2>&1 && pwd )"
  SOURCE="$(readlink "$SOURCE")"
  [[ $SOURCE != /* ]] && SOURCE="$DIR/$SOURCE"
done
_SCRIPT_DIRECTORY="$( cd -P "$( dirname "$SOURCE" )" >/dev/null 2>&1 && pwd )"


# Variables
export _USER_HOME=$(eval echo ~${SUDO_USER})
export _VER="5.0-beta5-next"
export _BASEDIR="${_SCRIPT_DIRECTORY}"
export _CURRDIR=$(pwd)
export _CONFDIR=${_CURRDIR}/${_CONFDIRNAME}
export _BUILDDIR=${_CONFDIR}/build
export _FILESDIR=${_BASEDIR}/files
export _IMAGEDIR=${_FILESDIR}/images


# Creating Directories
mkdir -p "${_IMAGEDIR}"


# Check if configuration file is present
if [ ! -f ${_CONFDIR}/cryptmypi.conf ]; then
    cat << EOF
ERROR: No 'cryptmypi.conf' file found in the config folder!

    Copy one of the directories in examples/ and edit its cryptmypi.conf.

Exiting ...
EOF
    exit 1
fi


# Load configuration file
. ${_CONFDIR}/cryptmypi.conf


# Overriding _BLKDEV if _BLKDEV_OVERRIDE set
[ -z "${_BLKDEV_OVERRIDE}" ] || _BLKDEV=${_BLKDEV_OVERRIDE}


# Load the board description
if [ -z "${_BOARD}" ]; then
    echo "ERROR: _BOARD is not set in ${_CONFDIRNAME}/cryptmypi.conf."
    echo "If this is a profile for cryptmypi 4.x: they do not work with 5.x, but 4.x is"
    echo "still there, on the branch 4.x. To switch to it, type:"
    echo "    git checkout 4.x"
    echo "Exiting ..."
    exit 1
fi
if [ ! -f "${_BASEDIR}/boards/${_BOARD}.conf" ]; then
    echo "ERROR: No '${_BOARD}.conf' file found in ${_BASEDIR}/boards/. Exiting ..."
    exit 1
fi
. "${_BASEDIR}/boards/${_BOARD}.conf"


# The stages run in the build directory
[[ "${_BLKDEV}" == /* ]] || _BLKDEV="${_CURRDIR}/${_BLKDEV}"


# Configuration dependent variables
export _IMAGENAME=$(basename "${_IMAGEURL}")
# A file of your own is used where it is. With sudo ~ would be the home directory of root
case "${_IMAGEURL}" in
    "~/"*) export _IMAGEFILE="${_USER_HOME}/${_IMAGEURL:2}" ;;
    /*)    export _IMAGEFILE="${_IMAGEURL}" ;;
    *)     export _IMAGEFILE="${_IMAGEDIR}/${_IMAGENAME}" ;;
esac


############################
# Load Script Base Functions
############################
echo "Loading functions..."
for _FN in ${_BASEDIR}/functions/*.fns
do
    if [ -e ${_FN} ]; then
        echo "- Loading $(basename ${_FN}) ..."
        source ${_FN}
        echo "  ... $(basename ${_FN}) loaded!"
    fi
done


############################
# Validate All Preconditions
############################
myhooks preconditions
recipe_show


############################
# STAGE 1 Image Preparation
############################
stage1(){
    cat << EOF
###############################################################################
                               C R Y P T M Y P I
                               ---- Stage 1 ----
v${_VER}
###############################################################################
EOF
    myhooks "stage1"
}


############################
# STAGE 2 Write
############################
stage2(){
    # Show Stage2 menu
    cat << EOF

###############################################################################
                               C R Y P T M Y P I
                               ---- Stage 2 ----
v${_VER}
###############################################################################
EOF

    restore_output
    cat << EOF

Cryptmypi will overwrite ${_BLKDEV} with:
    - image:    ${_IMAGENAME}
    - board:    ${_BOARD}${_MODEL:+, model ${_MODEL}}
    - hostname: ${_HOSTNAME}
    - encrypted: $([ -f "${_BUILDDIR}/encrypt" ] && echo yes || echo no)
    - nuke password: $([ -s "${_BUILDDIR}/root${_NUKE_HASH}" ] && echo yes || echo no)
    - unlock over the network: $([ -f "${_BUILDDIR}/root${_DROPBEAR_DIR}/authorized_keys" ] && echo yes || echo no)
    - phone home: $([ -d "${_BUILDDIR}/root${_PHONEHOME_DIR}" ] && echo yes || echo no)

EOF

    # Not written as "$_STAGE2_CONFIRM && { ... } || { ... }": the second part
    # would also run, and confirm, if read fails (end of input, ctrl-d)
    local _CONTINUE
    if $_STAGE2_CONFIRM; then
        read -p "Press enter to continue."

        cat << EOF

##################### W A R N I N G #####################
This process can damage your local install if the script
has the wrong block device for your system.

******************** P l e a s e ************************
Double check and know you have the correct block device
you want to overwrite.

##################### W A R N I N G #####################
  ** ** ** There is no undoing these actions! ** ** **
  ** ** **  If you are unsure DO NOT proceed. ** ** **

-------------------Sanity Check Prompt ------------------
This is a listing of your system block devices:

$(lsblk)

And below is the block device to be used with the script:

block device:  ${_BLKDEV}

If the block device is wrong DO NOT continue. Adjust the
block device in the cryptmypi.conf file located in the
config directory.

To continue type in the phrase 'Yes, do as I say!'
EOF

        echo -n ": "
        read _CONTINUE
    else
        echo "STAGE2 confirmation set to FALSE: skipping confirmation"
        echo "STAGE2 will execute (assuming 'Yes, do as I say!' input) ..."
        _CONTINUE='Yes, do as I say!'
    fi

    redirect_output
    case "${_CONTINUE}" in
        'Yes, do as I say!')
            myhooks "stage2"
            ;;
        *)
            restore_output
            echo "Abort."
            exit 1
            ;;
    esac
}


############################
# EXECUTION LOGIC FLOW
############################
# Logic execution routine
execute(){
    mkdir -p ${_BUILDDIR}
    cd ${_BUILDDIR}
    case "$1" in
        'both')
            echo "# Executing both stages #######################################################"
            stage1
            stage2
            ;;
        'stage2')
            echo "# Executing stage2 only #######################################################"
            stage2
            ;;
        *)
            ;;
    esac
}


# Cleanup EXIT Trap
cleanup(){
    image_cleanup
}
trap cleanup EXIT


# Main logic routine
main(){
    if [ ! -d ${_BUILDDIR} ]; then
        execute "both"
    else
        restore_output
        echo "Build directory already exists: ${_BUILDDIR}"

        local _CONTINUE
        while true
        do
            if $_STAGE1_CONFIRM; then
                read -p "Rebuild? (y/N) " _CONTINUE
            elif $_STAGE1_REBUILD; then
                echo "STAGE1 confirmation set to FALSE: STAGE1 will be rebuilt ..."
                _CONTINUE='y'
            else
                echo "STAGE1 confirmation set to FALSE: Skipping STAGE1 ..."
                _CONTINUE='n'
            fi

            redirect_output
            echo ""
            case "${_CONTINUE,,}" in
                y|yes)
                    echo "Removing current build files..."
                    $_SIMULATE || rm -Rf ${_BUILDDIR}
                    execute "both"
                    break;
                    ;;
                ''|n|no)
                    execute "stage2"
                    break;
                    ;;
                *)
                    echo "Please answer y or n."
                    restore_output
                    ;;
            esac
        done
    fi
}
main


echo "Goodbye from cryptmypi (${_VER})."
exit 0
