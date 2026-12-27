{******************************************************************************}
{                                                                              }
{  DelphiDoom: net library - the protocol a Quake III program speaks           }
{  (com_protocol): 68 of Quake III 1.32, 70 and 71 of OpenArena, 71 of         }
{  ioquake3 with the legacy 68                                                 }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): demo_protocols  }
{  and PROTOCOL_VERSION of qcommon.h, CL_WalkDemoExt and CL_PlayDemo_f of      }
{  cl_main.c. Copyright (C) 1999-2005 id Software, Inc. The legacy protocol    }
{  (com_legacyprotocol, PROTOCOL_LEGACY_VERSION, the compat of                 }
{  SV_DirectConnect, CL_Record_f and CL_WalkDemoExt) is based on ioquake3      }
{  (GPL v2 or later).                                                          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Net.Q3.ProtocolProfile;
{$I DelphiDoom.Net.Q3.inc}

interface

uses
  System.SysUtils;

type
  /// <summary>
  ///   The protocol of a program (com_protocol, and com_legacyprotocol for ioquake3): the number the server and the
  ///   client put in the serverinfo, the userinfo, "getinfo" and the name of the demos, and the channel they use.
  ///   68 is Quake III 1.32 (the default), 70 OpenArena 0.8.0, 71 OpenArena 0.8.1 to 0.8.8: the three have the
  ///   netchan of 1.32 (no checksum, the xor of the packets) and the same messages (the real cl_parse.c of 1.32 reads
  ///   the real demos of OpenArena .dm_70 and .dm_71 to the last byte). That OpenArena 71 has the channel of 1.32 is
  ///   read from the strings of oa_ded.exe ("challengeResponse %i", "challengeResponse %i %s", no "%d %d %d", no
  ///   com_legacyprotocol): no OpenArena was run. The profile of ioquake3 (Ioquake3: 71 with the legacy 68, checked
  ///   against the sources of ioquake3) speaks 71 with the checksum of the netchan, the challenge of the client and
  ///   no xor, and the 68 of 1.32 ("compat") with a peer that only knows it. OpenArena 71 and ioquake3 71 have the
  ///   same number and do not understand each other: com_legacyprotocol tells them apart. A value type: the
  ///   composition root makes it and hands it on
  /// </summary>
  TQ3ProtocolProfile = record
  strict private
    FVersion: Integer;
    FLegacyVersion: Integer;
  public
    const
      /// <summary>PROTOCOL_VERSION of Quake III 1.32, PROTOCOL_LEGACY_VERSION of ioquake3</summary>
      QUAKE3_VERSION = 68;
      /// <summary>The protocol of OpenArena 0.8.0 (its demos are .dm_70)</summary>
      OPENARENA_080_VERSION = 70;
      /// <summary>The protocol of OpenArena 0.8.1 to 0.8.8 (its demos are .dm_71)</summary>
      OPENARENA_VERSION = 71;
      /// <summary>PROTOCOL_VERSION of ioquake3</summary>
      IOQUAKE3_VERSION = 71;
      /// <summary>GAMENAME_FOR_MASTER of ioquake3: the game name of "getchallenge"</summary>
      IOQUAKE3_GAME_NAME = 'Quake3Arena';
      /// <summary>The folder of the demos</summary>
      DEMO_FOLDER = 'demos/';
    /// <summary>The profile of Quake III 1.32 (68)</summary>
    class function Default: TQ3ProtocolProfile; static;
    /// <summary>The profile of ioquake3: com_protocol 71 and com_legacyprotocol 68</summary>
    class function Ioquake3: TQ3ProtocolProfile; static;
    /// <summary>True for 68, 70 and 71, the protocols a program can speak</summary>
    class function IsSupported(AVersion: Integer): Boolean; static;
    /// <summary>The profile of a supported protocol; False (and the default) for any other number</summary>
    class function TryForVersion(AVersion: Integer; out AProfile: TQ3ProtocolProfile): Boolean; static;
    /// <summary>
    ///   The profile of com_protocol and com_legacyprotocol: a legacy of 0 (OpenArena and 1.32 have none) is
    ///   TryForVersion; 71 with 68 is the profile of ioquake3; 68 with 68 is 1.32 (ioquake3 with com_protocol 68
    ///   speaks only the legacy protocol). False (and the default) for anything else
    /// </summary>
    class function TryForVersions(AVersion, ALegacyVersion: Integer; out AProfile: TQ3ProtocolProfile): Boolean;
      static;
    /// <summary>
    ///   The protocols of the demos that can be played whatever the profile: demo_protocols of 1.32 (66, 67, 68)
    ///   and the two of OpenArena, whose messages are the same
    /// </summary>
    class function DemoProtocols: TArray<Integer>; static;
    /// <summary>True when a demo of that protocol can be played</summary>
    class function CanPlayDemo(AProtocol: Integer): Boolean; static;
    /// <summary>
    ///   CL_PlayDemo_f: the protocol of a name that ends with ".dm_NN" (case not minded). False when the name has
    ///   no such extension; AProtocol is then 0
    /// </summary>
    class function TryDemoExtension(const AName: string; out AProtocol: Integer): Boolean; static;
    /// <summary>"demos/AName.dm_AProtocol"</summary>
    class function DemoFileName(const AName: string; AProtocol: Integer): string; static;
    /// <summary>
    ///   SV_DirectConnect: whether the protocol of a "connect" is accepted, and on which channel. For ioquake3 the
    ///   legacy number (when it is above 0) gives the channel of 1.32 (ACompat True) and com_protocol the one with
    ///   the checksum; for the other profiles only com_protocol is accepted, always on the channel of 1.32
    /// </summary>
    function AcceptsConnect(AVersion: Integer; out ACompat: Boolean): Boolean;
    /// <summary>
    ///   CL_WalkDemoExt: the protocols to try, in order, for a demo named without its extension. For 68 the order
    ///   of 1.32 (66, 67, 68) and then 70 and 71, so that nothing changes for a demo of Quake III; for 70 and 71
    ///   of OpenArena the protocol of the profile first, then the other ones of DemoProtocols; for ioquake3 its
    ///   order (the legacy 68, com_protocol 71, then demo_protocols 67 and 66) and 70 last, which ioquake3 has not
    /// </summary>
    function DemoWalkOrder: TArray<Integer>;
    /// <summary>
    ///   CL_Record_f: the protocol in the name of a new demo, com_legacyprotocol for a connection on the channel of
    ///   1.32 (ACompat) of a profile that has a legacy protocol, com_protocol otherwise
    /// </summary>
    function RecordProtocol(ACompat: Boolean): Integer;
    /// <summary>The name of a new demo: "demos/AName.dm_" and RecordProtocol(ACompat)</summary>
    function RecordFileName(const AName: string; ACompat: Boolean = False): string;
    /// <summary>
    ///   The master server the client asks for the servers of Internet (globalservers): MASTER_SERVER_NAME of 1.32
    ///   and of ioquake3 for 68 and for the profile of ioquake3, sv_master1 of OpenArena (dpmaster.deathmask.net,
    ///   from its executables) for 70 and 71
    /// </summary>
    function MasterServer: string;
    /// <summary>True for the profile of ioquake3 (a legacy protocol above 0)</summary>
    function IsIoquake3: Boolean;
    /// <summary>The number of the protocol (com_protocol, the cvar "protocol")</summary>
    property Version: Integer read FVersion;
    /// <summary>com_legacyprotocol: 68 for ioquake3, 0 for the profiles that have none</summary>
    property LegacyVersion: Integer read FLegacyVersion;
  end;

implementation

const
  DEMO_EXTENSION = '.dm_';
  DEMO_EXTENSION_LENGTH = 6;
  // demo_protocols of 1.32 and the two of OpenArena
  PLAYABLE_DEMO_PROTOCOLS: array[0..4] of Integer = (66, 67, 68, 70, 71);
  // CL_WalkDemoExt of ioquake3: com_legacyprotocol, com_protocol, demo_protocols (67, 66); 70 is ours
  IOQUAKE3_WALK_ORDER: array[0..4] of Integer = (68, 71, 67, 66, 70);

{ TQ3ProtocolProfile }

class function TQ3ProtocolProfile.Default: TQ3ProtocolProfile;
begin
  Result.FVersion := QUAKE3_VERSION;
  Result.FLegacyVersion := 0;
end;

class function TQ3ProtocolProfile.Ioquake3: TQ3ProtocolProfile;
begin
  Result.FVersion := IOQUAKE3_VERSION;
  Result.FLegacyVersion := QUAKE3_VERSION;
end;

class function TQ3ProtocolProfile.IsSupported(AVersion: Integer): Boolean;
begin
  Result := (AVersion = QUAKE3_VERSION) or (AVersion = OPENARENA_080_VERSION) or (AVersion = OPENARENA_VERSION);
end;

class function TQ3ProtocolProfile.TryForVersion(AVersion: Integer; out AProfile: TQ3ProtocolProfile): Boolean;
begin
  Result := IsSupported(AVersion);
  AProfile := Default;
  if Result then
    AProfile.FVersion := AVersion;
end;

class function TQ3ProtocolProfile.TryForVersions(AVersion, ALegacyVersion: Integer;
  out AProfile: TQ3ProtocolProfile): Boolean;
begin
  if ALegacyVersion = 0 then
    Exit(TryForVersion(AVersion, AProfile));
  AProfile := Default;
  Result := ALegacyVersion = QUAKE3_VERSION;
  if Result and (AVersion = IOQUAKE3_VERSION) then
    AProfile := Ioquake3
  else
    Result := Result and (AVersion = QUAKE3_VERSION);
end;

class function TQ3ProtocolProfile.DemoProtocols: TArray<Integer>;
var
  LIndex: Integer;
begin
  SetLength(Result, Length(PLAYABLE_DEMO_PROTOCOLS));
  for LIndex := 0 to High(PLAYABLE_DEMO_PROTOCOLS) do
    Result[LIndex] := PLAYABLE_DEMO_PROTOCOLS[LIndex];
end;

class function TQ3ProtocolProfile.CanPlayDemo(AProtocol: Integer): Boolean;
var
  LKnown: Integer;
begin
  for LKnown in PLAYABLE_DEMO_PROTOCOLS do
    if LKnown = AProtocol then
      Exit(True);
  Result := False;
end;

class function TQ3ProtocolProfile.TryDemoExtension(const AName: string; out AProtocol: Integer): Boolean;
var
  LExtension: string;
begin
  AProtocol := 0;
  LExtension := Copy(AName, Length(AName) - DEMO_EXTENSION_LENGTH + 1, DEMO_EXTENSION_LENGTH);
  Result := (Length(AName) > DEMO_EXTENSION_LENGTH) and SameText(Copy(LExtension, 1, Length(DEMO_EXTENSION)),
    DEMO_EXTENSION);
  // atoi of the C: two characters that are not a number give 0
  if Result then
    AProtocol := StrToIntDef(Copy(LExtension, Length(DEMO_EXTENSION) + 1, 2), 0);
end;

class function TQ3ProtocolProfile.DemoFileName(const AName: string; AProtocol: Integer): string;
begin
  Result := Format('%s%s%s%d', [DEMO_FOLDER, AName, DEMO_EXTENSION, AProtocol]);
end;

function TQ3ProtocolProfile.AcceptsConnect(AVersion: Integer; out ACompat: Boolean): Boolean;
begin
  // if(version > 0 && com_legacyprotocol->integer == version) compat = qtrue;
  ACompat := True;
  if (AVersion > 0) and (FLegacyVersion = AVersion) then
    Exit(True);
  Result := AVersion = FVersion;
  if Result then
    ACompat := not IsIoquake3;
end;

function TQ3ProtocolProfile.DemoWalkOrder: TArray<Integer>;
var
  LProtocol: Integer;
begin
  if IsIoquake3 then
  begin
    Result := nil;
    for LProtocol in IOQUAKE3_WALK_ORDER do
      Result := Result + [LProtocol];
    Exit;
  end;
  if FVersion = QUAKE3_VERSION then
    Exit(DemoProtocols);
  Result := [FVersion];
  for LProtocol in PLAYABLE_DEMO_PROTOCOLS do
    if LProtocol <> FVersion then
      Result := Result + [LProtocol];
end;

function TQ3ProtocolProfile.RecordProtocol(ACompat: Boolean): Integer;
begin
  if ACompat and (FLegacyVersion > 0) then
    Result := FLegacyVersion
  else
    Result := FVersion;
end;

function TQ3ProtocolProfile.RecordFileName(const AName: string; ACompat: Boolean): string;
begin
  Result := DemoFileName(AName, RecordProtocol(ACompat));
end;

function TQ3ProtocolProfile.MasterServer: string;
const
  // MASTER_SERVER_NAME of qcommon.h (1.32 and ioquake3)
  QUAKE3_MASTER = 'master.quake3arena.com';
  // sv_master1 of openarena.exe and oa_ded.exe
  OPENARENA_MASTER = 'dpmaster.deathmask.net';
begin
  if (FVersion = QUAKE3_VERSION) or IsIoquake3 then
    Result := QUAKE3_MASTER
  else
    Result := OPENARENA_MASTER;
end;

function TQ3ProtocolProfile.IsIoquake3: Boolean;
begin
  Result := FLegacyVersion > 0;
end;

end.
