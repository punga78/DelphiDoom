{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the Save and Restore of the classes      }
{                                                                              }
{  Port of Doom 3 (id Software): game\gamesys\SaveGame.cpp                     }
{  (idSaveGame::CallSave_r, idRestoreGame::CallRestore_r), the Save and        }
{  Restore members of idTypeInfo (game\gamesys\Class.h) and the regeneration   }
{  of the entities of idRestoreGame::RestoreObjects.                           }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.SaveClassTable;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.ClassSystem,
  DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>The <c>Save</c> member of one class (a static class procedure: what the class itself writes)</summary>
  TD3SaveProc = procedure(const AInstance: TD3Class; const ASave: ID3SaveGame);
  /// <summary>The <c>Restore</c> member of one class</summary>
  TD3RestoreProc = procedure(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
  /// <summary>What <c>RestoreObjects</c> does for an entity after every object is restored (UpdateVisuals, Present)</summary>
  TD3RegenerateProc = procedure(const AInstance: TD3Class);

  /// <summary>
  ///   The classes of a save: the <c>Save</c> and <c>Restore</c> that every class of the game declares (in the original
  ///   the members of its idTypeInfo), by class name. <c>SaveObject</c> is idSaveGame::CallSave_r: the members of the
  ///   classes of the object from the first superclass down, a class whose member is the same as its superclass's (it
  ///   registered none of its own) is skipped. Every class of a saved object must be registered, even with no member
  ///   of its own: a class that is not is an error that names it (a save never leaves out a class in silence).
  ///   Objects that are not of the game classes (the threads of the scripts) are handed to the external classes.
  /// </summary>
  TD3SaveClassTable = class(TInterfacedObject, ID3SaveClasses)
  strict private
    type
      TEntry = record
        Save: TD3SaveProc;
        Restore: TD3RestoreProc;
        Regenerate: TD3RegenerateProc;
      end;
    var
      FClassSystem: TD3ClassSystem;
      FEntries: TDictionary<TD3TypeInfo, TEntry>;
      FExternal: ID3SaveClasses;
    function FindEntry(const AType: TD3TypeInfo; out AEntry: TEntry): Boolean;
    function SaveOf(const AType: TD3TypeInfo): TD3SaveProc;
    function RestoreOf(const AType: TD3TypeInfo): TD3RestoreProc;
    procedure CheckRegistered(const AType: TD3TypeInfo);
    procedure CallSave(const AType: TD3TypeInfo; const AObject: TD3Class; const ASave: ID3SaveGame);
    procedure CallRestore(const AType: TD3TypeInfo; const AObject: TD3Class; const ARestore: ID3RestoreGame);
    function TypeOf(const AObject: TObject): TD3TypeInfo;
  public
    /// <summary>
    ///   The table of the classes of a class system (not owned; it must outlive the table). The external classes (may
    ///   be nil) answer for the objects that are not game classes and for the class names the system does not have.
    /// </summary>
    constructor Create(const AClassSystem: TD3ClassSystem; const AExternal: ID3SaveClasses = nil);
    destructor Destroy; override;
    /// <summary>
    ///   The <c>Save</c> and <c>Restore</c> of a declared class; nil for a class that has nothing of its own to save
    ///   (it uses the members of its superclass, as a class without them does in the original). Raises
    ///   EArgumentException for a class that is not declared.
    /// </summary>
    procedure RegisterClass(const AClassName: AnsiString; const ASave: TD3SaveProc; const ARestore: TD3RestoreProc);
    /// <summary>
    ///   What <c>RestoreObjects</c> does for the objects of this class and of its subclasses (the nearest class with
    ///   one decides); the class must be registered first
    /// </summary>
    procedure RegisterRegenerate(const AClassName: AnsiString; const ARegenerate: TD3RegenerateProc);
    /// <summary>Whether the class system declares a class of that name</summary>
    function IsDeclared(const AClassName: AnsiString): Boolean;
    /// <summary>True when the class and every superclass of it are registered (idClass always is)</summary>
    function IsSaveable(const AType: TD3TypeInfo): Boolean;
    /// <summary>idClass::GetClassname</summary>
    function GetClassname(const AObject: TObject): AnsiString;
    /// <summary>Whether the class of the object and its superclasses are registered (or the external classes say so)</summary>
    function CanSave(const AObject: TObject): Boolean;
    /// <summary>idSaveGame::CallSave_r</summary>
    procedure SaveObject(const AObject: TObject; const ASave: ID3SaveGame);
    /// <summary>idRestoreGame::CallRestore_r</summary>
    procedure RestoreObject(const AObject: TObject; const ARestore: ID3RestoreGame);
    /// <summary>idClass::GetClass( name )->CreateInstance(); nil for a class that is not declared</summary>
    function CreateInstance(const AClassName: AnsiString): TObject;
    /// <summary>The regeneration of the nearest class of the object that has one</summary>
    procedure Regenerate(const AObject: TObject);
  end;

implementation

uses
  DelphiDoom.D3Game.Types;

const
  SNotDeclared = 'TD3SaveClassTable: the class ''%s'' is not declared';
  SNotRegistered = 'TD3SaveClassTable: the class ''%s'' has no Save and Restore (it cannot be saved)';
  SNoClass = 'TD3SaveClassTable: an object of no game class (%s) in the save';
  SRootClass = 'idClass';

constructor TD3SaveClassTable.Create(const AClassSystem: TD3ClassSystem; const AExternal: ID3SaveClasses);
begin
  inherited Create;
  if not Assigned(AClassSystem) then
    raise EArgumentNilException.Create('AClassSystem');
  FClassSystem := AClassSystem;
  FExternal := AExternal;
  FEntries := TDictionary<TD3TypeInfo, TEntry>.Create;
end;

destructor TD3SaveClassTable.Destroy;
begin
  FEntries.Free;
  inherited Destroy;
end;

procedure TD3SaveClassTable.RegisterClass(const AClassName: AnsiString; const ASave: TD3SaveProc;
  const ARestore: TD3RestoreProc);
var
  LType: TD3TypeInfo;
  LEntry: TEntry;
begin
  LType := FClassSystem.GetClass(AClassName);
  if not Assigned(LType) then
    raise EArgumentException.CreateFmt(SNotDeclared, [string(AClassName)]);
  if not FEntries.TryGetValue(LType, LEntry) then
    LEntry := Default(TEntry);
  LEntry.Save := ASave;
  LEntry.Restore := ARestore;
  FEntries.AddOrSetValue(LType, LEntry);
end;

procedure TD3SaveClassTable.RegisterRegenerate(const AClassName: AnsiString; const ARegenerate: TD3RegenerateProc);
var
  LType: TD3TypeInfo;
  LEntry: TEntry;
begin
  LType := FClassSystem.GetClass(AClassName);
  if (not Assigned(LType)) or not FEntries.TryGetValue(LType, LEntry) then
    raise EArgumentException.CreateFmt(SNotRegistered, [string(AClassName)]);
  LEntry.Regenerate := ARegenerate;
  FEntries[LType] := LEntry;
end;

function TD3SaveClassTable.IsDeclared(const AClassName: AnsiString): Boolean;
begin
  Result := Assigned(FClassSystem.GetClass(AClassName));
end;

function TD3SaveClassTable.FindEntry(const AType: TD3TypeInfo; out AEntry: TEntry): Boolean;
begin
  Result := FEntries.TryGetValue(AType, AEntry);
end;

function TD3SaveClassTable.SaveOf(const AType: TD3TypeInfo): TD3SaveProc;
var
  LType: TD3TypeInfo;
  LEntry: TEntry;
begin
  // the member of the class, or the one it inherits (nil at idClass: idClass::Save does nothing)
  LType := AType;
  while Assigned(LType) do
  begin
    if FindEntry(LType, LEntry) and Assigned(LEntry.Save) then
    begin
      Result := LEntry.Save;
      Exit;
    end;
    LType := LType.Super;
  end;
  Result := nil;
end;

function TD3SaveClassTable.RestoreOf(const AType: TD3TypeInfo): TD3RestoreProc;
var
  LType: TD3TypeInfo;
  LEntry: TEntry;
begin
  LType := AType;
  while Assigned(LType) do
  begin
    if FindEntry(LType, LEntry) and Assigned(LEntry.Restore) then
    begin
      Result := LEntry.Restore;
      Exit;
    end;
    LType := LType.Super;
  end;
  Result := nil;
end;

function TD3SaveClassTable.IsSaveable(const AType: TD3TypeInfo): Boolean;
var
  LType: TD3TypeInfo;
  LEntry: TEntry;
begin
  LType := AType;
  while Assigned(LType) do
  begin
    if (LType.Name <> SRootClass) and not FindEntry(LType, LEntry) then
      Exit(False);
    LType := LType.Super;
  end;
  Result := True;
end;

procedure TD3SaveClassTable.CheckRegistered(const AType: TD3TypeInfo);
var
  LType: TD3TypeInfo;
  LEntry: TEntry;
begin
  LType := AType;
  while Assigned(LType) do
  begin
    if (LType.Name <> SRootClass) and not FindEntry(LType, LEntry) then
      raise ED3GameException.CreateFmt(SNotRegistered, [string(LType.Name)]);
    LType := LType.Super;
  end;
end;

procedure TD3SaveClassTable.CallSave(const AType: TD3TypeInfo; const AObject: TD3Class; const ASave: ID3SaveGame);
var
  LSave: TD3SaveProc;
  LSuperSave: TD3SaveProc;
begin
  LSave := SaveOf(AType);
  if Assigned(AType.Super) then
  begin
    CallSave(AType.Super, AObject, ASave);
    // the member was called at the level of the superclass
    LSuperSave := SaveOf(AType.Super);
    if @LSuperSave = @LSave then
      Exit;
  end;
  if Assigned(LSave) then
    LSave(AObject, ASave);
end;

procedure TD3SaveClassTable.CallRestore(const AType: TD3TypeInfo; const AObject: TD3Class;
  const ARestore: ID3RestoreGame);
var
  LRestore: TD3RestoreProc;
  LSuperRestore: TD3RestoreProc;
begin
  LRestore := RestoreOf(AType);
  if Assigned(AType.Super) then
  begin
    CallRestore(AType.Super, AObject, ARestore);
    LSuperRestore := RestoreOf(AType.Super);
    if @LSuperRestore = @LRestore then
      Exit;
  end;
  if Assigned(LRestore) then
    LRestore(AObject, ARestore);
end;

function TD3SaveClassTable.TypeOf(const AObject: TObject): TD3TypeInfo;
begin
  Result := nil;
  if AObject is TD3Class then
    Result := TD3Class(AObject).GetType;
end;

function TD3SaveClassTable.GetClassname(const AObject: TObject): AnsiString;
var
  LType: TD3TypeInfo;
begin
  LType := TypeOf(AObject);
  if Assigned(LType) then
    Exit(LType.Name);
  if not Assigned(FExternal) then
    raise ED3GameException.CreateFmt(SNoClass, [AObject.ClassName]);
  Result := FExternal.GetClassname(AObject);
end;

function TD3SaveClassTable.CanSave(const AObject: TObject): Boolean;
var
  LType: TD3TypeInfo;
begin
  LType := TypeOf(AObject);
  if Assigned(LType) then
    Result := IsSaveable(LType)
  else
    Result := Assigned(FExternal) and FExternal.CanSave(AObject);
end;

procedure TD3SaveClassTable.SaveObject(const AObject: TObject; const ASave: ID3SaveGame);
var
  LType: TD3TypeInfo;
begin
  LType := TypeOf(AObject);
  if not Assigned(LType) then
  begin
    if not Assigned(FExternal) then
      raise ED3GameException.CreateFmt(SNoClass, [AObject.ClassName]);
    FExternal.SaveObject(AObject, ASave);
    Exit;
  end;
  CheckRegistered(LType);
  CallSave(LType, TD3Class(AObject), ASave);
end;

procedure TD3SaveClassTable.RestoreObject(const AObject: TObject; const ARestore: ID3RestoreGame);
var
  LType: TD3TypeInfo;
begin
  LType := TypeOf(AObject);
  if not Assigned(LType) then
  begin
    if not Assigned(FExternal) then
      raise ED3GameException.CreateFmt(SNoClass, [AObject.ClassName]);
    FExternal.RestoreObject(AObject, ARestore);
    Exit;
  end;
  CheckRegistered(LType);
  CallRestore(LType, TD3Class(AObject), ARestore);
end;

function TD3SaveClassTable.CreateInstance(const AClassName: AnsiString): TObject;
var
  LType: TD3TypeInfo;
begin
  LType := FClassSystem.GetClass(AClassName);
  if Assigned(LType) then
    Exit(LType.CreateInstance);
  if Assigned(FExternal) then
    Exit(FExternal.CreateInstance(AClassName));
  Result := nil;
end;

procedure TD3SaveClassTable.Regenerate(const AObject: TObject);
var
  LType: TD3TypeInfo;
  LEntry: TEntry;
begin
  LType := TypeOf(AObject);
  if not Assigned(LType) then
  begin
    if Assigned(FExternal) then
      FExternal.Regenerate(AObject);
    Exit;
  end;
  while Assigned(LType) do
  begin
    if FindEntry(LType, LEntry) and Assigned(LEntry.Regenerate) then
    begin
      LEntry.Regenerate(TD3Class(AObject));
      Exit;
    end;
    LType := LType.Super;
  end;
end;

end.
