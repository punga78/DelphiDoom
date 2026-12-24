{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the classes of the save game }
{  harness (hA, hB, hC, hEntity of Tools\Verifica\255\harness_savegame.cpp)    }
{  and a class system that declares them                                       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.SaveClasses;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.DoomScript.EventRegistry, DelphiDoom.D3Game.Intf,
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.ClassSystem, DelphiDoom.D3Game.SaveGame.Intf,
  DelphiDoom.D3Game.SaveClassTable;

type
  /// <summary>The printer of the save game tests: the errors become ERROR lines, the rest is dropped</summary>
  TTestSavePrinter = class(TInterfacedObject, ID3GamePrinter)
  strict private
    FLines: TStrings;
  public
    /// <summary>A printer that writes the errors to the lines</summary>
    constructor Create(const ALines: TStrings);
    /// <summary>Dropped</summary>
    procedure Printf(const AText: AnsiString);
    /// <summary>Dropped</summary>
    procedure Warning(const AText: AnsiString);
    /// <summary>An ERROR line</summary>
    procedure Error(const AText: AnsiString);
  end;

  /// <summary>hA: an integer and a reference to another object</summary>
  // stile-ok: S05 le classi del harness stanno insieme come in harness_savegame.cpp
  TTestSaveA = class(TD3Class)
  public
    A: Integer;
    Link: TD3Class;
    /// <summary>hA::Save</summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>The Restore of the class</summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
  end;

  /// <summary>hB: no Save and Restore of its own</summary>
  TTestSaveB = class(TTestSaveA)
  end;

  /// <summary>hC: a float and a name</summary>
  TTestSaveC = class(TTestSaveB)
  public
    C: Single;
    Name: AnsiString;
    /// <summary>hC::Save</summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>The Restore of the class</summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
  end;

  /// <summary>hEntity: an integer; regenerated after a restore (two lines in the output)</summary>
  TTestSaveEntity = class(TD3Class)
  strict private
    FLines: TStrings;
  public
    A: Integer;
    /// <summary>An entity that writes its regeneration to the lines</summary>
    constructor Create(const ALines: TStrings);
    /// <summary>idEntity::Save of the harness</summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>The Restore of the class</summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
    /// <summary>UpdateVisuals and Present of the harness</summary>
    class procedure RegenerateClass(const AInstance: TD3Class); static;
  end;

  /// <summary>
  ///   The classes of the harness in a class system of their own and the table of their Save and Restore. The lines
  ///   receive what the regenerated entities and the errors print.
  /// </summary>
  TTestSaveClassRig = class
  strict private
    FEvents: TDoomScriptEventRegistry;
    FPrinter: ID3GamePrinter;
    FClassSystem: TD3ClassSystem;
    FClasses: ID3SaveClasses;
  public
    /// <summary>The class system with the classes of the harness and their table</summary>
    constructor Create(const ALines: TStrings);
    destructor Destroy; override;
    /// <summary>The printer of the errors</summary>
    property Printer: ID3GamePrinter read FPrinter;
    /// <summary>The class system (owned)</summary>
    property ClassSystem: TD3ClassSystem read FClassSystem;
    /// <summary>The table of the Save and Restore of the classes</summary>
    property Classes: ID3SaveClasses read FClasses;
  end;

implementation

{ TTestSavePrinter }

constructor TTestSavePrinter.Create(const ALines: TStrings);
begin
  inherited Create;
  FLines := ALines;
end;

procedure TTestSavePrinter.Printf(const AText: AnsiString);
begin
end;

procedure TTestSavePrinter.Warning(const AText: AnsiString);
begin
end;

procedure TTestSavePrinter.Error(const AText: AnsiString);
begin
  FLines.Add('ERROR ' + string(AText));
end;

{ TTestSaveA }

class procedure TTestSaveA.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
begin
  ASave.WriteInt(TTestSaveA(AInstance).A);
  ASave.WriteObject(TTestSaveA(AInstance).Link);
end;

class procedure TTestSaveA.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
begin
  TTestSaveA(AInstance).A := ARestore.ReadInt;
  TTestSaveA(AInstance).Link := TD3Class(ARestore.ReadObject);
end;

{ TTestSaveC }

class procedure TTestSaveC.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
begin
  ASave.WriteFloat(TTestSaveC(AInstance).C);
  ASave.WriteString(TTestSaveC(AInstance).Name);
end;

class procedure TTestSaveC.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
begin
  TTestSaveC(AInstance).C := ARestore.ReadFloat;
  TTestSaveC(AInstance).Name := ARestore.ReadString;
end;

{ TTestSaveEntity }

constructor TTestSaveEntity.Create(const ALines: TStrings);
begin
  inherited Create;
  FLines := ALines;
end;

class procedure TTestSaveEntity.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
begin
  ASave.WriteInt(TTestSaveEntity(AInstance).A);
end;

class procedure TTestSaveEntity.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
begin
  TTestSaveEntity(AInstance).A := ARestore.ReadInt;
end;

class procedure TTestSaveEntity.RegenerateClass(const AInstance: TD3Class);
var
  LEntity: TTestSaveEntity;
begin
  LEntity := TTestSaveEntity(AInstance);
  LEntity.FLines.Add(Format('PRESENT UpdateVisuals %d', [LEntity.A]));
  LEntity.FLines.Add(Format('PRESENT Present %d', [LEntity.A]));
end;

{ TTestSaveClassRig }

constructor TTestSaveClassRig.Create(const ALines: TStrings);
var
  LTable: TD3SaveClassTable;
begin
  inherited Create;
  FEvents := TDoomScriptEventRegistry.Create;
  FPrinter := TTestSavePrinter.Create(ALines);
  FClassSystem := TD3ClassSystem.Create(FPrinter, FEvents, nil);
  FClassSystem.Declare('hA', 'idClass',
    function: TD3Class
    begin
      Result := TTestSaveA.Create;
    end, TD3Class.SpawnClass);
  FClassSystem.Declare('hB', 'hA',
    function: TD3Class
    begin
      Result := TTestSaveB.Create;
    end, TD3Class.SpawnClass);
  FClassSystem.Declare('hC', 'hB',
    function: TD3Class
    begin
      Result := TTestSaveC.Create;
    end, TD3Class.SpawnClass);
  // a class that is declared and never registered in the table (it cannot be saved)
  FClassSystem.Declare('hX', 'hA',
    function: TD3Class
    begin
      Result := TTestSaveA.Create;
    end, TD3Class.SpawnClass);
  FClassSystem.Declare('hEntity', 'idClass',
    function: TD3Class
    begin
      Result := TTestSaveEntity.Create(ALines);
    end, TD3Class.SpawnClass);
  FClassSystem.Init;
  LTable := TD3SaveClassTable.Create(FClassSystem);
  FClasses := LTable;
  LTable.RegisterClass('hA', TTestSaveA.SaveClass, TTestSaveA.RestoreClass);
  LTable.RegisterClass('hB', nil, nil);
  LTable.RegisterClass('hC', TTestSaveC.SaveClass, TTestSaveC.RestoreClass);
  LTable.RegisterClass('hEntity', TTestSaveEntity.SaveClass, TTestSaveEntity.RestoreClass);
  LTable.RegisterRegenerate('hEntity', TTestSaveEntity.RegenerateClass);
end;

destructor TTestSaveClassRig.Destroy;
begin
  FClasses := nil;
  if Assigned(FClassSystem) then
    FClassSystem.ReleaseHandlers;
  FClassSystem.Free;
  FPrinter := nil;
  FEvents.Free;
  inherited Destroy;
end;

end.
