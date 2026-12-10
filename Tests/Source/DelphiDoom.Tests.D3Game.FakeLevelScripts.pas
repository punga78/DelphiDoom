{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - a fake of the level scripts  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.FakeLevelScripts;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Classes, DelphiDoom.D3Game.Intf;

type
  /// <summary>Remembers the files it is asked to compile; <c>Exists</c> is its answer</summary>
  TD3FakeLevelScripts = class(TInterfacedObject, ID3LevelScripts)
  strict private
    FAsked: TStringList;
    FExists: Boolean;
  public
    /// <summary>No file asked yet; there is no script</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>Records the name and answers <c>Exists</c></summary>
    function CompileLevelScript(const AFileName: AnsiString): Boolean;
    /// <summary>The names asked, in order</summary>
    property Asked: TStringList read FAsked;
    /// <summary>Whether the level has a script</summary>
    property Exists: Boolean read FExists write FExists;
  end;

implementation

constructor TD3FakeLevelScripts.Create;
begin
  inherited Create;
  FAsked := TStringList.Create;
end;

destructor TD3FakeLevelScripts.Destroy;
begin
  FAsked.Free;
  inherited Destroy;
end;

function TD3FakeLevelScripts.CompileLevelScript(const AFileName: AnsiString): Boolean;
begin
  FAsked.Add(string(AFileName));
  Result := FExists;
end;

end.
