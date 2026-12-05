# MirrorLink native phone-window toolbar

This Apache-2.0 code is compiled into pinned scrcpy 4.1, with the integration
patch included here. `script/build_scrcpy.sh` verifies the source archives,
builds static dependencies for macOS 13 on arm64/x86_64, and applies this patch.
The upstream server and checked-in original binaries are not modified.

Each MirrorLink-owned child inherits a private Unix datagram socket as stdin.
An explicit environment marker and socket-type check enable the toolbar.
Actions are enums, never shell commands. The parent validates the active
session token, original device route, presentation mode, busy state and paths.
The control channel is private to the two processes. Browser viewers only have
read access to a separate, temporary HTTP endpoint when the host starts sharing.

Toolbar buttons, native file panels, installation and recording confirmations,
operation status and cancellation all belong to the actual SDL Cocoa window.
Routine progress and successful results do not open a popover automatically.
More retains status and cancellation; a new failure can still open its details.
More also offers Connect Another Phone, which asks the parent to restore its
single main window without restarting any mirroring session. The parent closes
that main window only after a newly started session reports its video texture.
An already-open status popover refreshes as the operation changes.
AppKit confirmation buttons resolve explicitly because SDL owns its event loop.
File open/save panels use AppKit's modal return value instead of deferred sheet
completion handlers: cancelling or choosing a file restores controls immediately,
including APK confirmation and recording save cancellation. Closing a session
cancels its owned panel and prevents a late file action.
State is bilingual, bounded, nonblocking and deduplicated. Socket buffers are
configured above Darwin's default 2 KB to fit localized states and media paths.

Shift-Command-S uses the focused SDL window's camera action. Display power uses
the connected scrcpy controller. Browser viewing binds one LAN address and
accepts requests from its subnet with an unguessable link for up to one hour.
Viewers request JPEGs from the existing decoded video. One serial encoder
coalesces requests, caps the long side at 1280 pixels and skips unchanged frames.
Ending the share, leaving that network or closing the mirror cancels connections.

The signed nested `MirrorLinkWindow.app` gives these windows a distinct native
identity. The compatibility `Contents/MacOS/scrcpy` link stays inside the
application bundle. It uses no Accessibility permissions or injected libraries.
All runtime outputs remain under the project work directory; source archives
and modifications accompany the public release for rebuilding/relinking.
