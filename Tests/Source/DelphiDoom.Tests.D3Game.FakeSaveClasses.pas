{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the classes of a save that   }
{  holds no objects (the save and the restore of a part of an entity)          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.FakeSaveClasses;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Classes, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   <c>ID3SaveClasses</c> of a save that is only written and read by hand (the parts of an entity): no class, no
  ///   object
  /// </summary>
  TD3FakeSaveClasses = class(TInterfacedObject, ID3SaveClasses)
  public
    /// <summary>Empty</summary>
    function GetClassname(const AObject: TObject): AnsiString;
    /// <summary>False</summary>
    function CanSave(const AObject: TObject): Boolean;
    /// <summary>Nothing</summary>
    procedure SaveObject(const AObject: TObject; const ASave: ID3SaveGame);
    /// <summary>Nothing</summary>
    procedure RestoreObject(const AObject: TObject; const ARestore: ID3RestoreGame);
    /// <summary>nil</summary>
    function CreateInstance(const AClassName: AnsiString): TObject;
    /// <summary>Nothing</summary>
    procedure Regenerate(const AObject: TObject);
    /// <summary>A save on the stream over these classes</summary>
    class function CreateSave(const AStream: TStream): ID3SaveGame; static;
    /// <summary>A restore from the start of the stream over these classes</summary>
    class function CreateRestore(const AStream: TStream): ID3RestoreGame; static;
  end;

implementation

uses
  DelphiDoom.D3Game.SaveGame, DelphiDoom.D3Game.RestoreGame;

function TD3FakeSaveClasses.GetClassname(const AObject: TObject): AnsiString;
begin
  Result := '';
end;

function TD3FakeSaveClasses.CanSave(const AObject: TObject): Boolean;
begin
  Result := False;
end;

procedure TD3FakeSaveClasses.SaveObject(const AObject: TObject; const ASave: ID3SaveGame);
begin
end;

procedure TD3FakeSaveClasses.RestoreObject(const AObject: TObject; const ARestore: ID3RestoreGame);
begin
end;

function TD3FakeSaveClasses.CreateInstance(const AClassName: AnsiString): TObject;
begin
  Result := nil;
end;

procedure TD3FakeSaveClasses.Regenerate(const AObject: TObject);
begin
end;

class function TD3FakeSaveClasses.CreateSave(const AStream: TStream): ID3SaveGame;
begin
  Result := TD3SaveGame.Create(AStream, TD3FakeSaveClasses.Create, nil, nil);
end;

class function TD3FakeSaveClasses.CreateRestore(const AStream: TStream): ID3RestoreGame;
begin
  AStream.Position := 0;
  Result := TD3RestoreGame.Create(AStream, TD3FakeSaveClasses.Create, nil, nil, nil);
end;

end.
