{******************************************************************************}
{                                                                              }
{  DelphiDoom: net library - the protocol a Quake III program speaks           }
{  (com_protocol): 68 of Quake III 1.32, 70 and 71 of OpenArena                }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): demo_protocols  }
{  and PROTOCOL_VERSION of qcommon.h, CL_WalkDemoExt and CL_PlayDemo_f of      }
{  cl_main.c, as ioquake3 changed them (com_protocol first, but for 68).       }
{  Copyright (C) 1999-2005 id Software, Inc.                                   }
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
  ///   The protocol of a program (com_protocol): the number the server and the client put in the serverinfo, the
  ///   userinfo, "getinfo" and the name of the demos. 68 is Quake III 1.32 (the default), 70 OpenArena 0.8.0, 71
  ///   OpenArena 0.8.1 to 0.8.8. The messages are the same for the three: the real cl_parse.c of 1.32 reads the
  ///   real demos of OpenArena 0.8.0 (.dm_70) and 0.8.8 (.dm_71) to the last byte (Tests\Data\Net\demos), and the
  ///   engine of OpenArena 0.8.8 ("ioq3+oa 1.36_SVN1910M") has no "com_legacyprotocol", so it predates the netchan
  ///   with the checksum of the later ioquake3 protocol 71 (a deduction from its strings: no OpenArena server was
  ///   tried). A value type: the composition root makes it and hands it on
  /// </summary>
  TQ3ProtocolProfile = record
  strict private
    FVersion: Integer;
  public
    const
      /// <summary>PROTOCOL_VERSION of Quake III 1.32</summary>
      QUAKE3_VERSION = 68;
      /// <summary>The protocol of OpenArena 0.8.0 (its demos are .dm_70)</summary>
      OPENARENA_080_VERSION = 70;
      /// <summary>The protocol of OpenArena 0.8.1 to 0.8.8 (its demos are .dm_71)</summary>
      OPENARENA_VERSION = 71;
      /// <summary>The folder of the demos</summary>
      DEMO_FOLDER = 'demos/';
    /// <summary>The profile of Quake III 1.32 (68)</summary>
    class function Default: TQ3ProtocolProfile; static;
    /// <summary>True for 68, 70 and 71, the protocols a program can speak</summary>
    class function IsSupported(AVersion: Integer): Boolean; static;
    /// <summary>The profile of a supported protocol; False (and the default) for any other number</summary>
    class function TryForVersion(AVersion: Integer; out AProfile: TQ3ProtocolProfile): Boolean; static;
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
    ///   CL_WalkDemoExt: the protocols to try, in order, for a demo named without its extension. For 68 the order
    ///   of 1.32 (66, 67, 68) and then 70 and 71, so that nothing changes for a demo of Quake III; for 70 and 71
    ///   the one of ioquake3: the protocol of the profile first, then the other ones of DemoProtocols
    /// </summary>
    function DemoWalkOrder: TArray<Integer>;
    /// <summary>The name of a new demo: "demos/AName.dm_" and the protocol of the profile</summary>
    function RecordFileName(const AName: string): string;
    /// <summary>
    ///   The master server the client asks for the servers of Internet (globalservers): MASTER_SERVER_NAME of 1.32
    ///   for 68, sv_master1 of OpenArena (dpmaster.deathmask.net, from its executables) for 70 and 71
    /// </summary>
    function MasterServer: string;
    /// <summary>The number of the protocol (com_protocol, the cvar "protocol")</summary>
    property Version: Integer read FVersion;
  end;

implementation

const
  DEMO_EXTENSION = '.dm_';
  DEMO_EXTENSION_LENGTH = 6;
  // demo_protocols of 1.32 and the two of OpenArena
  PLAYABLE_DEMO_PROTOCOLS: array[0..4] of Integer = (66, 67, 68, 70, 71);

{ TQ3ProtocolProfile }

class function TQ3ProtocolProfile.Default: TQ3ProtocolProfile;
begin
  Result.FVersion := QUAKE3_VERSION;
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

function TQ3ProtocolProfile.DemoWalkOrder: TArray<Integer>;
var
  LProtocol: Integer;
begin
  if FVersion = QUAKE3_VERSION then
    Exit(DemoProtocols);
  Result := [FVersion];
  for LProtocol in PLAYABLE_DEMO_PROTOCOLS do
    if LProtocol <> FVersion then
      Result := Result + [LProtocol];
end;

function TQ3ProtocolProfile.RecordFileName(const AName: string): string;
begin
  Result := DemoFileName(AName, FVersion);
end;

function TQ3ProtocolProfile.MasterServer: string;
const
  // MASTER_SERVER_NAME of qcommon.h
  QUAKE3_MASTER = 'master.quake3arena.com';
  // sv_master1 of openarena.exe and oa_ded.exe
  OPENARENA_MASTER = 'dpmaster.deathmask.net';
begin
  if FVersion = QUAKE3_VERSION then
    Result := QUAKE3_MASTER
  else
    Result := OPENARENA_MASTER;
end;

end.
