{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - what the client gives to the system     }
{  calls of cgame and ui (state of the client, keys, sound, cinematics, the     }
{  renderer, the server lists)                                                  }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): cl_cgame.c,      }
{  cl_ui.c, cl_keys.c. Copyright (C) 1999-2005 Id Software, Inc. This unit is   }
{  derived from the Quake III Arena source code and is therefore available      }
{  under the GNU General Public License, version 2 or (at your option) any      }
{  later version.                                                               }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.Client.Intf;

interface

uses
  System.SysUtils, DelphiDoom.Qvm.Intf, DelphiDoom.Q3Host.Client.Types;

type
  /// <summary>
  ///   cl.gameState, cl.snapshots, clc.serverCommands and cl.cmds as the system calls of cgame read them
  ///   (CL_GetGameState, CL_GetCurrentSnapshotNumber, CL_GetSnapshot, CL_GetServerCommand, CL_GetUserCmd ...)
  /// </summary>
  IQ3HostClientState = interface
    ['{91E4A7C3-2D58-4B06-A3F9-6C0D8E15B742}']
    /// <summary>The gameState_t: 20100 bytes (the offsets of the strings, the data, the count)</summary>
    function GameState: TBytes;
    /// <summary>
    ///   GetConfigString of cl_ui.c: False for an index out of range and for a string that was never set (its
    ///   offset is 0)
    /// </summary>
    function TryGetConfigString(AIndex: Integer; out AValue: AnsiString): Boolean;
    /// <summary>CL_GetCurrentSnapshotNumber</summary>
    procedure CurrentSnapshotNumber(out ANumber, AServerTime: Integer);
    /// <summary>CL_GetSnapshot: False when the snapshot is gone or was not valid; an error for a number not yet received</summary>
    function TryGetSnapshot(ANumber: Integer; out ASnapshot: TQ3HostSnapshot): Boolean;
    /// <summary>
    ///   CL_GetServerCommand: the command is tokenized for CG_ARGC and CG_ARGV; False for the commands the client
    ///   keeps for itself (the big configstrings that are not complete yet, a changed configstring that did not
    ///   change). A reliable command that was cycled out or not received yet is an error
    /// </summary>
    function GetServerCommand(ANumber: Integer): Boolean;
    /// <summary>CL_GetCurrentCmdNumber</summary>
    function CurrentCommandNumber: Integer;
    /// <summary>CL_GetUserCmd: False when the command was overwritten in the circular buffer</summary>
    function TryGetUserCmd(ANumber: Integer; out ACommand: TQ3HostUserCmd): Boolean;
    /// <summary>CL_SetUserCmdValue</summary>
    procedure SetUserCmdValue(AValue: Integer; ASensitivity: Single);
    /// <summary>CL_AddReliableCommand (CG_SENDCLIENTCOMMAND)</summary>
    procedure AddReliableCommand(const AText: AnsiString);
  end;

  /// <summary>GetClientState of cl_ui.c (the connection of the client)</summary>
  IQ3HostUiConnection = interface
    ['{4A8D1F67-B3C2-4E90-8D15-F2A6C70E9B34}']
    /// <summary>The connection state of the client as the ui module reads it (uiClientState_t).</summary>
    function GetClientState: TQ3HostUiClientState;
  end;

  /// <summary>The small calls that need the machine around the modules: the hunk, the screen, the clipboard</summary>
  IQ3HostClientSystem = interface
    ['{C7B03E52-1A94-4D68-9F2E-0B5D6A83E417}']
    /// <summary>Hunk_MemoryRemaining</summary>
    function MemoryRemaining: Integer;
    /// <summary>SCR_UpdateScreen (CG_UPDATESCREEN, UI_UPDATESCREEN)</summary>
    procedure UpdateScreen;
    /// <summary>Sys_GetClipboardData: empty when there is nothing</summary>
    function ClipboardText: AnsiString;
  end;

  /// <summary>The keys and what is bound to them (cl_keys.c)</summary>
  IQ3HostKeys = interface
    ['{2F60A9D4-85E1-4C37-B0A2-D18E3C57F946}']
    /// <summary>Key_IsDown (-1 and numbers out of 0..255 are never down)</summary>
    function IsDown(AKey: Integer): Boolean;
    /// <summary>
    ///   cls.keyCatchers: the bit mask of what receives the key events (console, ui, message, cgame).
    /// </summary>
    function GetCatcher: Integer;
    /// <summary>Sets cls.keyCatchers.</summary>
    procedure SetCatcher(AValue: Integer);
    /// <summary>Key_GetKey: the first key bound to the text (ignoring case), -1 if there is none</summary>
    function GetKey(const ABinding: AnsiString): Integer;
    /// <summary>Key_KeynumToString</summary>
    function KeynumToString(AKey: Integer): AnsiString;
    /// <summary>Key_GetBinding: empty when the key has none</summary>
    function GetBinding(AKey: Integer): AnsiString;
    /// <summary>Key_SetBinding: binds the command text to the key.</summary>
    procedure SetBinding(AKey: Integer; const ABinding: AnsiString);
    /// <summary>key_overstrikeMode: True when typed text replaces the character under the cursor.</summary>
    function GetOverstrikeMode: Boolean;
    /// <summary>Sets key_overstrikeMode.</summary>
    procedure SetOverstrikeMode(AValue: Boolean);
    /// <summary>Key_ClearStates</summary>
    procedure ClearStates;
  end;

  /// <summary>The sound calls of cgame and ui (snd_public.h); the origins point into the memory of the program</summary>
  IQ3HostSound = interface
    ['{B5D82E10-7C39-4A64-8E1B-3F0A92C6D578}']
    /// <summary>
    ///   S_RegisterSound: the handle of the sound; ACompressed tells that it may be loaded compressed.
    /// </summary>
    function RegisterSound(const AName: AnsiString; ACompressed: Boolean): Integer;
    /// <summary>AOrigin is nil for a sound that follows the entity</summary>
    procedure StartSound(AOrigin: PQ3HostVec3; AEntityNumber, AEntityChannel, ASfx: Integer);
    /// <summary>S_StartLocalSound: plays the sound on the channel with no position.</summary>
    procedure StartLocalSound(ASfx, AChannelNumber: Integer);
    /// <summary>
    ///   S_ClearLoopingSounds: stops the looping sounds added with AddLoopingSound; with AKillAll also
    ///   the real ones.
    /// </summary>
    procedure ClearLoopingSounds(AKillAll: Boolean);
    /// <summary>
    ///   S_AddLoopingSound: a loop for the entity at the origin, valid for this frame only (it must be
    ///   added every frame).
    /// </summary>
    procedure AddLoopingSound(AEntityNumber: Integer; const AOrigin, AVelocity: TQ3HostVec3; ASfx: Integer);
    /// <summary>
    ///   S_AddRealLoopingSound: a loop for the entity that ClearLoopingSounds does not stop unless it
    ///   kills all.
    /// </summary>
    procedure AddRealLoopingSound(AEntityNumber: Integer; const AOrigin, AVelocity: TQ3HostVec3; ASfx: Integer);
    /// <summary>S_StopLoopingSound: stops the loop of the entity.</summary>
    procedure StopLoopingSound(AEntityNumber: Integer);
    /// <summary>S_UpdateEntityPosition: the new origin of an entity for its sounds.</summary>
    procedure UpdateEntityPosition(AEntityNumber: Integer; const AOrigin: TQ3HostVec3);
    /// <summary>
    ///   S_Respatialize: sets the listener (entity, head position, axis) and whether it is under water.
    /// </summary>
    procedure Respatialize(AEntityNumber: Integer; const AHead: TQ3HostVec3; const AAxis: TQ3HostAxis;
      AInWater: Integer);
    /// <summary>S_StartBackgroundTrack: plays the intro track once, then loops the loop track.</summary>
    procedure StartBackgroundTrack(const AIntro, ALoop: AnsiString);
    /// <summary>S_StopBackgroundTrack: stops the background music.</summary>
    procedure StopBackgroundTrack;
  end;

  /// <summary>The cinematic calls (CIN_*); the handles and statuses are the ones of cl_cin.c</summary>
  IQ3HostCinematics = interface
    ['{E1A47D38-9B02-4F5C-A6D3-80C7B2F5149E}']
    /// <summary>CIN_PlayCinematic: the handle, -1 when the file cannot be played</summary>
    function Play(const AName: AnsiString; AX, AY, AWidth, AHeight, ASystemBits: Integer): Integer;
    /// <summary>CIN_StopCinematic: e_status</summary>
    function Stop(AHandle: Integer): Integer;
    /// <summary>CIN_RunCinematic: e_status</summary>
    function Run(AHandle: Integer): Integer;
    /// <summary>CIN_DrawCinematic: draws the current frame of the cinematic.</summary>
    procedure Draw(AHandle: Integer);
    /// <summary>CIN_SetExtents: moves and resizes the rectangle the cinematic is drawn in.</summary>
    procedure SetExtents(AHandle, AX, AY, AWidth, AHeight: Integer);
  end;

  /// <summary>
  ///   The renderer as cgame and ui use it (the re.* calls of cl_cgame.c and cl_ui.c). The structures stay in the
  ///   memory of the program: the renderer reads what it needs from AMemory at the address, as the C does through
  ///   a pointer
  /// </summary>
  IQ3HostRenderer = interface
    ['{6D3B8A15-F2C7-4E09-B1A4-5E70C9D32F86}']
    /// <summary>RE_LoadWorldMap: loads the map to render.</summary>
    procedure LoadWorld(const AName: AnsiString);
    /// <summary>RE_RegisterModel: the handle of the model.</summary>
    function RegisterModel(const AName: AnsiString): Integer;
    /// <summary>RE_RegisterSkin: the handle of the skin.</summary>
    function RegisterSkin(const AName: AnsiString): Integer;
    /// <summary>RE_RegisterShader: the handle of the shader; 0 is the default shader.</summary>
    function RegisterShader(const AName: AnsiString): Integer;
    /// <summary>RE_RegisterShaderNoMip: the handle of a shader for 2D drawing, without mipmaps.</summary>
    function RegisterShaderNoMip(const AName: AnsiString): Integer;
    /// <summary>re.RegisterFont: fills the fontInfo_t at AFontAddress</summary>
    procedure RegisterFont(const AMemory: IQvmMemory; const AName: AnsiString; APointSize, AFontAddress: Integer);
    /// <summary>RE_ClearScene: empties the entities, polygons and lights of the scene.</summary>
    procedure ClearScene;
    /// <summary>re.AddRefEntityToScene: the refEntity_t at the address</summary>
    procedure AddRefEntityToScene(const AMemory: IQvmMemory; AAddress: Integer);
    /// <summary>re.AddPolyToScene: ANumVerts polyVert_t at the address, ANumPolys polygons</summary>
    procedure AddPolyToScene(const AMemory: IQvmMemory; AShader, ANumVerts, AVertsAddress, ANumPolys: Integer);
    /// <summary>
    ///   RE_AddLightToScene, or RE_AddAdditiveLightToScene when AAdditive: a light with intensity and
    ///   colour.
    /// </summary>
    procedure AddLightToScene(const AOrigin: TQ3HostVec3; AIntensity, ARed, AGreen, ABlue: Single;
      AAdditive: Boolean);
    /// <summary>re.RenderScene: the refdef_t at the address</summary>
    procedure RenderScene(const AMemory: IQvmMemory; AAddress: Integer);
    /// <summary>re.SetColor: four floats at the address, or NULL (address 0) for white</summary>
    procedure SetColor(const AMemory: IQvmMemory; AAddress: Integer);
    /// <summary>
    ///   RE_StretchPic: draws the shader in the rectangle with the texture coordinates S1,T1 to S2,T2.
    /// </summary>
    procedure DrawStretchPic(AX, AY, AWidth, AHeight, AS1, AT1, AS2, AT2: Single; AShader: Integer);
    /// <summary>re.ModelBounds: writes the two vectors</summary>
    procedure ModelBounds(const AMemory: IQvmMemory; AModel, AMinsAddress, AMaxsAddress: Integer);
    /// <summary>re.LerpTag: fills the orientation_t at ATagAddress; the result is qtrue when the tag exists</summary>
    function LerpTag(const AMemory: IQvmMemory; ATagAddress, AModel, AStartFrame, AEndFrame: Integer;
      AFraction: Single; const ATagName: AnsiString): Integer;
    /// <summary>R_inPVS: nonzero when the second point is in the potentially visible set of the first.</summary>
    function InPVS(const APoint1, APoint2: TQ3HostVec3): Integer;
    /// <summary>re.LightForPoint: fills the three vectors (the lights are the addresses); qfalse when there is no light grid</summary>
    function LightForPoint(const AMemory: IQvmMemory; const APoint: TQ3HostVec3;
      AAmbientAddress, ADirectedAddress, ALightDirAddress: Integer): Integer;
    /// <summary>R_RemapShader: draws the new shader in place of the old one, with a time offset.</summary>
    procedure RemapShader(const AOldShader, ANewShader, ATimeOffset: AnsiString);
    /// <summary>re.MarkFragments: the number of fragments written (a renderer without decals writes none)</summary>
    function MarkFragments(const AMemory: IQvmMemory; ANumPoints, APointsAddress, AProjectionAddress,
      AMaxPoints, APointBufferAddress, AMaxFragments, AFragmentBufferAddress: Integer): Integer;
    /// <summary>The glconfig_t the client keeps (cls.glconfig): 11332 bytes</summary>
    function GlConfig: TBytes;
  end;

  /// <summary>The server lists and the pings the menus show (LAN_* of cl_ui.c and the ping queue of cl_main.c)</summary>
  IQ3HostLan = interface
    ['{0C9E5B71-4D83-4A26-96F0-A7B1D3E8C254}']
    /// <summary>LAN_LoadCachedServers: loads the saved server lists.</summary>
    procedure LoadCachedServers;
    /// <summary>LAN_SaveServersToCache: saves the server lists.</summary>
    procedure SaveCachedServers;
    /// <summary>LAN_AddServer: 1 added, 0 already there, -1 source unknown or list full</summary>
    function AddServer(ASource: Integer; const AName, AAddress: AnsiString): Integer;
    /// <summary>LAN_RemoveServer: removes the server with the address from the list of the source.</summary>
    procedure RemoveServer(ASource: Integer; const AAddress: AnsiString);
    /// <summary>LAN_GetServerCount: the number of servers in the list of the source.</summary>
    function GetServerCount(ASource: Integer): Integer;
    /// <summary>LAN_GetServerAddress: the address of the server as text.</summary>
    function GetServerAddressString(ASource, AIndex: Integer): AnsiString;
    /// <summary>LAN_GetServerInfo: the info string ("" for an index out of range)</summary>
    function GetServerInfo(ASource, AIndex: Integer): AnsiString;
    /// <summary>LAN_GetServerPing: the ping of the server in milliseconds.</summary>
    function GetServerPing(ASource, AIndex: Integer): Integer;
    /// <summary>
    ///   LAN_MarkServerVisible: shows or hides the server in the menu; an index of -1 is every server of
    ///   the source.
    /// </summary>
    procedure MarkServerVisible(ASource, AIndex: Integer; AVisible: Boolean);
    /// <summary>LAN_ServerIsVisible: True when the server is shown in the menu.</summary>
    function ServerIsVisible(ASource, AIndex: Integer): Boolean;
    /// <summary>
    ///   LAN_UpdateVisiblePings: starts pings for the visible servers; True while some are waiting for an
    ///   answer.
    /// </summary>
    function UpdateVisiblePings(ASource: Integer): Boolean;
    /// <summary>LAN_ResetPings: forgets the pings of the source.</summary>
    procedure ResetPings(ASource: Integer);
    /// <summary>
    ///   LAN_CompareServers: the order of two servers of the source by sort key and direction (negative,
    ///   0 or positive).
    /// </summary>
    function CompareServers(ASource, ASortKey, ASortDirection, AServer1, AServer2: Integer): Integer;
    /// <summary>CL_GetPingQueueCount: the number of ping requests in use.</summary>
    function GetPingQueueCount: Integer;
    /// <summary>CL_ClearPing: frees the slot of the ping queue; an index out of range does nothing.</summary>
    procedure ClearPing(AIndex: Integer);
    /// <summary>CL_GetPing: the address and the ping time; an empty slot is "" and 0</summary>
    procedure GetPing(AIndex: Integer; out AAddress: AnsiString; out APingTime: Integer);
    /// <summary>CL_GetPingInfo: the info string of a ping request; empty for an empty slot.</summary>
    function GetPingInfo(AIndex: Integer): AnsiString;
    /// <summary>CL_ServerStatus: qtrue when a status string arrived (it is then AStatus)</summary>
    function ServerStatus(const AAddress: AnsiString; out AStatus: AnsiString): Integer;
  end;

implementation

end.
