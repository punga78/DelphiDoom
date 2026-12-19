{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - a fake of the change of        }
{  fs_game in place                                                            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.GameFolderFake;
{$I DelphiDoom.Tests.inc}

interface

uses
  System.Classes, DelphiDoom.Quake3.GameFolder.Intf;

type
  /// <summary>FS_Restart with a new fs_game that writes "game X" (or "game X invalid") and may refuse a folder</summary>
  TQ3FakeGameFolder = class(TInterfacedObject, IQ3GameFolderRestarter)
  strict private
    FCalls: TStrings;
    FCurrent: string;
    FRefused: string;
    FInvalid: string;
  public
    /// <summary>The lines are not owned; ARefused may not be written, AInvalid has no default.cfg (empty: none)</summary>
    constructor Create(const ACalls: TStrings; const ARefused, AInvalid: string);
    /// <summary>The last folder changed to</summary>
    function CurrentGame: string;
    /// <summary>False for the refused folder</summary>
    function CanChange(const AGame: string): Boolean;
    /// <summary>Writes the line; False for the invalid folder, which stays out</summary>
    function Change(const AGame: string): Boolean;
  end;

implementation

constructor TQ3FakeGameFolder.Create(const ACalls: TStrings; const ARefused, AInvalid: string);
begin
  inherited Create;
  FCalls := ACalls;
  FRefused := ARefused;
  FInvalid := AInvalid;
end;

function TQ3FakeGameFolder.CurrentGame: string;
begin
  Result := FCurrent;
end;

function TQ3FakeGameFolder.CanChange(const AGame: string): Boolean;
begin
  Result := (FRefused = '') or (AGame <> FRefused);
end;

function TQ3FakeGameFolder.Change(const AGame: string): Boolean;
begin
  Result := (FInvalid = '') or (AGame <> FInvalid);
  if Result then
  begin
    FCalls.Add('game ' + AGame);
    FCurrent := AGame;
  end
  else
    FCalls.Add('game ' + AGame + ' invalid');
end;

end.
