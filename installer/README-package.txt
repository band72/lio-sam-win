LIO-SAM for Windows (lio-sam-win)
=================================

Turns a recorded lidar and IMU survey into a 3D map. No ROS, WSL or other software is needed:
everything is in this folder.

Start
-----
Double-click "LIO-SAM Viewer.cmd" (or bin\lio-sam-viewer.exe). Choose File > "Import bag...", pick your recording
(.mcap, .db3 or .bag) and lidar, then "Run".

The command line program is bin\lio-sam-offline.exe; run it without arguments for help, for example:

    lio-sam-offline.cmd process C:\data\survey.mcap --sensor velodyne/vlp16 --out C:\data\survey-map

Record an Ouster lidar
----------------------
In the viewer: File > "Record from Ouster...". When Windows Firewall asks, allow the viewer to use the network;
without that, no lidar data arrives.

The folder recorder\ holds the same as a script, which needs Python (python.org). Copy the folder somewhere of
your own first, such as Documents, because an update replaces everything here. Then follow its README.md.

Requirements
------------
- Windows 10 or 11, 64-bit, with a processor that has AVX2 (Intel since 2013, AMD since 2015).
- 16 GB of memory is recommended for long recordings.
- Keep the folder together: the programs need the files beside them. You may move or rename the folder.
- File and folder names may use any language. Paths longer than 260 characters work only once Windows allows
  them: an administrator sets "Enable Win32 long paths" (Group Policy) or LongPathsEnabled=1 under
  HKLM\SYSTEM\CurrentControlSet\Control\FileSystem.

Guide: in the viewer, Help > Step-by-step guide (F1); no internet needed.
On the web: https://github.com/band72/lio-sam-offline/tree/main/docs/guide
Licences: NOTICE.md, licenses\ and THIRD_PARTY_NOTICES.txt.
