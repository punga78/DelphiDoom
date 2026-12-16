{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - the check of a pure client             }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): sv_client.c     }
{  (SV_VerifyPaks_f). Copyright (C) 1999-2005 Id Software, Inc. This unit is   }
{  derived from the Quake III Arena source code and is therefore available     }
{  under the GNU General Public License, version 2 or (at your option) any     }
{  later version.                                                              }
{                                                                              }
{******************************************************************************}
{$Q-}
{$R-}
unit DelphiDoom.Q3Host.PureVerifier;
{$I DelphiDoom.Q3Host.inc}

// Overflow and range checks are off: the checksums are 32 bit ints that wrap.

interface

uses
  System.SysUtils;

type
  /// <summary>What SV_VerifyPaks_f decides about a "cp" command</summary>
  TQ3PureVerdict = (
    /// <summary>The command is from a feed the server has left behind: nothing changes</summary>
    Outdated,
    /// <summary>The client has loaded what the server has: pureAuthentic</summary>
    Authentic,
    /// <summary>It has not: the client is dropped</summary>
    Unpure);

  /// <summary>What the server knows when a "cp" arrives (the pure checksums are the ones with the feed of the level)</summary>
  TQ3PureExpectation = record
    /// <summary>FS_FileIsInPAK("vm/cgame.qvm") and FS_FileIsInPAK("vm/ui.qvm") found a pak</summary>
    GameFilesFound: Boolean;
    CgameChecksum: Integer;
    UiChecksum: Integer;
    /// <summary>FS_LoadedPakPureChecksums: the checksums of the paks the server loaded, separated by blanks</summary>
    ServerChecksums: AnsiString;
    /// <summary>sv.checksumFeed</summary>
    ChecksumFeed: Integer;
    /// <summary>sv.checksumFeedServerId</summary>
    FeedServerId: Integer;
  end;

  /// <summary>
  ///   The body of SV_VerifyPaks_f when sv_pure is not 0: the first two checksums are the cgame and the ui the server
  ///   expects, then "@", then the paks the client referenced and last the encoded number of them. The client may not
  ///   name a pak twice, nor one the server did not load. The tokens are the ones of the command, "cp" first
  /// </summary>
  // stile-ok: S05 record di parametri usato solo da questa classe
  TQ3PureVerifier = class
  strict private
    class function Atoi(const AText: AnsiString): Integer; static;
    class function Token(const AArguments: TArray<AnsiString>; AIndex: Integer): AnsiString; static;
    class function ServerList(const AText: AnsiString): TArray<Integer>; static;
  public
    /// <summary>The verdict on the tokens of a "cp" command</summary>
    class function Verify(const AArguments: TArray<AnsiString>; const AExpected: TQ3PureExpectation): TQ3PureVerdict; static;
  end;

implementation

// atoi of the C runtime: blanks, a sign, digits; a value out of range stops at the limit
class function TQ3PureVerifier.Atoi(const AText: AnsiString): Integer;
var
  LIndex: Integer;
  LNegative: Boolean;
  LValue: Int64;
begin
  LIndex := 1;
  while (LIndex <= Length(AText)) and (AText[LIndex] in [#9..#13, ' ']) do
    Inc(LIndex);
  LNegative := False;
  if (LIndex <= Length(AText)) and (AText[LIndex] in ['+', '-']) then
  begin
    LNegative := AText[LIndex] = '-';
    Inc(LIndex);
  end;
  LValue := 0;
  while (LIndex <= Length(AText)) and (AText[LIndex] in ['0'..'9']) do
  begin
    LValue := LValue * 10 + (Ord(AText[LIndex]) - Ord('0'));
    if LValue > Int64(High(Integer)) + 1 then
      LValue := Int64(High(Integer)) + 1;
    Inc(LIndex);
  end;
  if LNegative then
    LValue := -LValue;
  if LValue > High(Integer) then
    Result := High(Integer)
  else if LValue < Low(Integer) then
    Result := Low(Integer)
  else
    Result := Integer(LValue);
end;

// Cmd_Argv: an empty string out of range
class function TQ3PureVerifier.Token(const AArguments: TArray<AnsiString>; AIndex: Integer): AnsiString;
begin
  if (AIndex >= 0) and (AIndex < Length(AArguments)) then
    Result := AArguments[AIndex]
  else
    Result := '';
end;

// Cmd_TokenizeString of the checksums of the paks: at most 1024 of them
class function TQ3PureVerifier.ServerList(const AText: AnsiString): TArray<Integer>;
var
  LStart, LStop, LCount: Integer;
begin
  Result := nil;
  LCount := 0;
  LStart := 1;
  while (LStart <= Length(AText)) and (LCount < 1024) do
  begin
    while (LStart <= Length(AText)) and (AText[LStart] <= ' ') do
      Inc(LStart);
    if LStart > Length(AText) then
      Break;
    LStop := LStart;
    while (LStop <= Length(AText)) and (AText[LStop] > ' ') do
      Inc(LStop);
    SetLength(Result, LCount + 1);
    Result[LCount] := Atoi(Copy(AText, LStart, LStop - LStart));
    Inc(LCount);
    LStart := LStop;
  end;
end;

class function TQ3PureVerifier.Verify(const AArguments: TArray<AnsiString>;
  const AExpected: TQ3PureExpectation): TQ3PureVerdict;
var
  LCount, LIndex, LOther, LNext, LPaks, LChecksum: Integer;
  LClient, LServer: TArray<Integer>;
  LFound, LGood: Boolean;
begin
  LGood := AExpected.GameFilesFound;
  LCount := Length(AArguments);
  // we may get incoming cp sequences from a previous checksumFeed: since serverId is a frame count, it always goes up
  if Atoi(Token(AArguments, 1)) < AExpected.FeedServerId then
    Exit(TQ3PureVerdict.Outdated);
  LNext := 2;
  // we basically use this while loop to avoid using 'goto'
  while LGood do
  begin
    // must be at least 6: "cp serverId cgame ui @ firstref ... numChecksums"
    if LCount < 6 then
    begin
      LGood := False;
      Break;
    end;
    // verify first to be the cgame checksum
    if (Copy(Token(AArguments, LNext), 1, 1) = '@') or (Atoi(Token(AArguments, LNext)) <> AExpected.CgameChecksum) then
    begin
      LGood := False;
      Break;
    end;
    Inc(LNext);
    // verify the second to be the ui checksum
    if (Copy(Token(AArguments, LNext), 1, 1) = '@') or (Atoi(Token(AArguments, LNext)) <> AExpected.UiChecksum) then
    begin
      LGood := False;
      Break;
    end;
    Inc(LNext);
    // should be sitting at the delimeter now
    if Copy(Token(AArguments, LNext), 1, 1) <> '@' then
    begin
      LGood := False;
      Break;
    end;
    Inc(LNext);
    // store checksums since tokenization is not re-entrant
    SetLength(LClient, 0);
    while LNext < LCount do
    begin
      SetLength(LClient, Length(LClient) + 1);
      LClient[High(LClient)] := Atoi(Token(AArguments, LNext));
      Inc(LNext);
    end;
    // store number to compare against (minus one cause the last is the number of checksums)
    LPaks := Length(LClient) - 1;
    // make sure none of the client check sums are the same so the client can't send 5 the same checksums
    for LIndex := 0 to LPaks - 1 do
      for LOther := 0 to LPaks - 1 do
        if (LIndex <> LOther) and (LClient[LIndex] = LClient[LOther]) then
          LGood := False;
    if not LGood then
      Break;
    // check if the client has provided any pure checksums of pk3 files not loaded by the server
    LServer := ServerList(AExpected.ServerChecksums);
    for LIndex := 0 to LPaks - 1 do
    begin
      LFound := False;
      for LOther := 0 to High(LServer) do
        if LClient[LIndex] = LServer[LOther] then
        begin
          LFound := True;
          Break;
        end;
      if not LFound then
      begin
        LGood := False;
        Break;
      end;
    end;
    if not LGood then
      Break;
    // check if the number of checksums was correct
    LChecksum := AExpected.ChecksumFeed;
    for LIndex := 0 to LPaks - 1 do
      LChecksum := LChecksum xor LClient[LIndex];
    LChecksum := LChecksum xor LPaks;
    if LChecksum <> LClient[LPaks] then
      LGood := False;
    Break;
  end;
  if LGood then
    Result := TQ3PureVerdict.Authentic
  else
    Result := TQ3PureVerdict.Unpure;
end;

end.
