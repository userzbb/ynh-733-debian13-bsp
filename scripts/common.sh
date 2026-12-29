# Shared paths for the AI733 build scripts.
#
# To move the build tree, either edit BUILD_DIR here (one place) or override
# any variable from the environment:
#
#   BUILD_DIR=/opt/ai733-build ./scripts/make-image-v612.sh
#
# The defaults match the Ubuntu build VM layout used for the published images.

: "${BUILD_DIR:=/home/miku/ai733-build}"
: "${ROOTFS2:=$BUILD_DIR/rootfs2}"
: "${ROOTFS3:=$BUILD_DIR/rootfs3}"
: "${VENDOR612_DIR:=$BUILD_DIR/vendor-6.12}"
: "${PARTS_DIR:=$BUILD_DIR/parts}"
: "${BOARD_DIR:=$BUILD_DIR/board}"
: "${PATCH_DIR:=$BUILD_DIR/patches}"
