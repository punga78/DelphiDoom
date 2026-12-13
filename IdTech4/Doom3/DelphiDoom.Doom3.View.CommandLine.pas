{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 map viewer - command line                                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.View.CommandLine;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Doom3.View.Types;

type
  /// <summary>
  ///   <c>Doom3 -viewmap +set fs_basepath folder +map name</c>: the same commands of <c>-headless</c>, of which the
  ///   viewer reads the cvars of the folders and the map
  /// </summary>
  TD3ViewCommandLine = class sealed
  strict private
    class procedure ApplyCVar(const AName, AValue: string; var AOptions: TD3ViewOptions); static;
  public
    /// <summary>True when <c>-viewmap</c> is among the options of the program, before the first + command</summary>
    class function IsRequested(const AArguments: TArray<string>): Boolean; static;
    /// <summary>
    ///   Reads the arguments over the given defaults; False when <c>-viewmap</c> or the map are missing or an
    ///   option of the program is unknown
    /// </summary>
    class function TryParse(const AArguments: TArray<string>; var AOptions: TD3ViewOptions): Boolean; static;
  end;

implementation

const
  SViewMapOption = '-viewmap';
  SSetCommand = '+set';
  SMapCommand = '+map';

class function TD3ViewCommandLine.IsRequested(const AArguments: TArray<string>): Boolean;
var
  LArgument: string;
begin
  for LArgument in AArguments do
  begin
    if LArgument.StartsWith('+') then
      Break;
    if SameText(LArgument, SViewMapOption) then
      Exit(True);
  end;
  Result := False;
end;

class procedure TD3ViewCommandLine.ApplyCVar(const AName, AValue: string; var AOptions: TD3ViewOptions);
begin
  if SameText(AName, 'fs_basepath') then
    AOptions.BasePath := AValue
  else if SameText(AName, 'fs_savepath') then
    AOptions.SavePath := AValue
  else if SameText(AName, 'fs_cdpath') then
    AOptions.CdPath := AValue
  else if SameText(AName, 'fs_devpath') then
    AOptions.DevPath := AValue
  else if SameText(AName, 'fs_game') then
    AOptions.Game := AValue
  else if SameText(AName, 'fs_game_base') then
    AOptions.GameBase := AValue;
end;

class function TD3ViewCommandLine.TryParse(const AArguments: TArray<string>; var AOptions: TD3ViewOptions): Boolean;
var
  LIndex: Integer;
  LInCommands: Boolean;
  LArgument: string;
begin
  LInCommands := False;
  LIndex := 0;
  while LIndex <= High(AArguments) do
  begin
    LArgument := AArguments[LIndex];
    if LArgument.StartsWith('+') then
    begin
      LInCommands := True;
      if SameText(LArgument, SSetCommand) and (LIndex + 2 <= High(AArguments)) then
      begin
        ApplyCVar(AArguments[LIndex + 1], AArguments[LIndex + 2], AOptions);
        Inc(LIndex, 2);
      end
      else if SameText(LArgument, SMapCommand) and (LIndex < High(AArguments)) then
      begin
        Inc(LIndex);
        AOptions.MapName := AArguments[LIndex];
      end;
    end
    else if not LInCommands and not SameText(LArgument, SViewMapOption) then
      Exit(False);
    Inc(LIndex);
  end;
  Result := IsRequested(AArguments) and (AOptions.MapName <> '');
end;

end.
