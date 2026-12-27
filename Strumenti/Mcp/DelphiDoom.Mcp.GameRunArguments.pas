{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - the arguments of the game for game_run             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.GameRunArguments;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Mcp.GameRun.Types;

type
  /// <summary>
  ///   The arguments of a run of the game without a window (docs\PARITA_MOTORE.md, 2 ter): a closed
  ///   list of options, each value made from a checked field of the settings, never text of the
  ///   request
  /// </summary>
  TMcpGameRunArguments = class
  public
    /// <summary>
    ///   The values of -warp for a map: ExMy (x and y from 1 to 9) gives two, MAPxx (01 to 99) one.
    ///   EMcpToolException for another name
    /// </summary>
    class function WarpOf(const AMap: string): TArray<string>; static;
    /// <summary>
    ///   -nowindow -data -config -iwad [-file...] -warp -skill -autodemo -framedump -statehash
    ///   -dontsavedefaults [-devparm]
    /// </summary>
    class function Build(const ASettings: TMcpGameRunSettings): TArray<string>; static;
  end;

implementation

uses
  DelphiDoom.Mcp.Types;

resourcestring
  SBadMap = 'The map "%s" is not ExMy (x and y from 1 to 9) or MAPxx (01 to 99)';
  SBadFrameTic = 'The tic of the frame (%d) must be less than the tics of the run (%d)';

{ TMcpGameRunArguments }

class function TMcpGameRunArguments.WarpOf(const AMap: string): TArray<string>;
var
  LMap: string;
  LNumber: Integer;
begin
  LMap := UpperCase(AMap);
  if (Length(LMap) = 4) and (LMap[1] = 'E') and CharInSet(LMap[2], ['1'..'9']) and (LMap[3] = 'M') and
    CharInSet(LMap[4], ['1'..'9']) then
    Exit(TArray<string>.Create(LMap.Substring(1, 1), LMap.Substring(3, 1)));
  if (Length(LMap) = 5) and LMap.StartsWith('MAP') and CharInSet(LMap[4], ['0'..'9']) and
    CharInSet(LMap[5], ['0'..'9']) then
  begin
    LNumber := StrToInt(Copy(LMap, 4, 2));
    if LNumber >= 1 then
      Exit(TArray<string>.Create(IntToStr(LNumber)));
  end;
  raise EMcpToolException.CreateFmt(SBadMap, [AMap]);
end;

class function TMcpGameRunArguments.Build(const ASettings: TMcpGameRunSettings): TArray<string>;
var
  LFile: string;
begin
  if (ASettings.FrameTic < 0) or (ASettings.FrameTic >= ASettings.Tics) then
    raise EMcpToolException.CreateFmt(SBadFrameTic, [ASettings.FrameTic, ASettings.Tics]);
  Result := ['-nowindow', '-data', ExcludeTrailingPathDelimiter(ASettings.DataFolder),
    '-config', ASettings.ConfigFile, '-iwad', ASettings.Iwad];
  if Length(ASettings.Files) > 0 then
  begin
    Result := Result + ['-file'];
    for LFile in ASettings.Files do
      Result := Result + [LFile];
  end;
  Result := Result + ['-warp'] + WarpOf(ASettings.Map) + ['-skill', IntToStr(ASettings.Skill),
    '-autodemo', IntToStr(ASettings.Seed), IntToStr(ASettings.Tics),
    '-framedump', IntToStr(ASettings.FrameTic), ASettings.FrameFile,
    '-statehash', ASettings.StateFile, '-dontsavedefaults'];
  if ASettings.DeveloperMode then
    Result := Result + ['-devparm'];
end;

end.
