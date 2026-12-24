{******************************************************************************}
{                                                                              }
{  DelphiDoom: TableExport library - the factory: the composition root         }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.TableExport.Factory;

{$I DelphiDoom.TableExport.inc}

interface

uses
  DelphiDoom.TableExport.Types, DelphiDoom.TableExport.Intf, DelphiDoom.TableExport.Profile,
  DelphiDoom.TableExport.DataFiles.Intf, DelphiDoom.TableExport.DataTool.Intf;

type
  /// <summary>The only place that knows the classes behind the TableExport contracts</summary>
  TTableExportFactory = class
  public
    /// <summary>The writer of the patch (DEH)</summary>
    class function CreateDehWriter(AGame: TExportGame; const AThings: IExportThingSource;
      const AStates: IExportStateSource; const AWeapons: IExportWeaponSource;
      const ASettings: IExportSettingsSource; const AFlags: IExportFlagNames;
      const ALookups: IExportLookups): IExportDehWriter; static;
    /// <summary>The writer of the CSV tables</summary>
    class function CreateCsvWriter(const AStates: IExportStateSource;
      const AEnums: IExportEnumNames): IExportCsvWriter; static;
    /// <summary>The writer of the ACTORDEF text</summary>
    class function CreateActorDefWriter(const AThings: IExportThingSource;
      const AStates: IExportStateSource; const AEnums: IExportEnumNames; const AFlags: IExportFlagNames;
      const ALookups: IExportLookups): IExportActorDefWriter; static;
    /// <summary>The writer of the WEAPONDEF text</summary>
    class function CreateWeaponDefWriter(AGame: TExportGame; const AWeapons: IExportWeaponSource;
      const AStates: IExportStateSource; const AEnums: IExportEnumNames;
      const AFlags: IExportFlagNames): IExportWeaponDefWriter; static;
    /// <summary>The writer of the owners of the states</summary>
    class function CreateStateOwnersWriter(const AStates: IExportStateSource;
      const ALookups: IExportLookups): IExportStateOwnersWriter; static;
    /// <summary>The writer of the Pascal source of the tables</summary>
    /// <param name="ABuiltInThings">The table before any patch; nil to use AThings</param>
    class function CreatePascalWriter(AGame: TExportGame; const AThings, ABuiltInThings: IExportThingSource;
      const AStates: IExportStateSource; const AEnums: IExportEnumNames; const AFlags: IExportFlagNames;
      const ALookups: IExportLookups): IExportPascalWriter; static;
    /// <summary>The tool that writes the tables as a DDTABLES file and checks them against one (issue #272)</summary>
    class function CreateDataTool(const AThings: IExportThingSource; const AStates: IExportStateSource;
      const ASounds: IExportSoundSource; const AActions: IExportActionCheck;
      const AFiles: IExportDataFiles): IExportDataTool; overload; static;
    /// <summary>
    ///   As above, a tool that writes the names of the enumerations of AEnums too (the sections NAMES, issue #272
    ///   slice 7)
    /// </summary>
    class function CreateDataTool(const AThings: IExportThingSource; const AStates: IExportStateSource;
      const ASounds: IExportSoundSource; const AActions: IExportActionCheck; const AFiles: IExportDataFiles;
      const AEnums: IExportEnumNames): IExportDataTool; overload; static;
    /// <summary>The writer of the Pascal unit with the data of a game, a record per line (issue #272)</summary>
    class function CreateInfoDataWriter(AGame: TExportGame; const AThings: IExportThingSource;
      const AStates: IExportStateSource; const ASounds: IExportSoundSource): IExportInfoDataWriter; overload; static;
    /// <summary>
    ///   As above, a writer that adds the compiler checks of the enumerations of the game against the names of
    ///   AEnums (issue #272, slice 7)
    /// </summary>
    class function CreateInfoDataWriter(AGame: TExportGame; const AThings: IExportThingSource;
      const AStates: IExportStateSource; const ASounds: IExportSoundSource;
      const AEnums: IExportEnumNames): IExportInfoDataWriter; overload; static;
  end;

implementation

uses
  DelphiDoom.TableExport.Profiles, DelphiDoom.TableExport.DehWriter, DelphiDoom.TableExport.CsvWriter,
  DelphiDoom.TableExport.ActorDefWriter, DelphiDoom.TableExport.WeaponDefWriter,
  DelphiDoom.TableExport.StateOwnersWriter, DelphiDoom.TableExport.PascalWriter,
  DelphiDoom.TableExport.DataTool, DelphiDoom.TableExport.InfoDataProfiles,
  DelphiDoom.TableExport.InfoDataWriter;

{ TTableExportFactory }

class function TTableExportFactory.CreateDehWriter(AGame: TExportGame; const AThings: IExportThingSource;
  const AStates: IExportStateSource; const AWeapons: IExportWeaponSource;
  const ASettings: IExportSettingsSource; const AFlags: IExportFlagNames;
  const ALookups: IExportLookups): IExportDehWriter;
begin
  Result := TExportDehWriter.Create(TExportProfiles.ForGame(AGame), AThings, AStates, AWeapons,
    ASettings, AFlags, ALookups);
end;

class function TTableExportFactory.CreateCsvWriter(const AStates: IExportStateSource;
  const AEnums: IExportEnumNames): IExportCsvWriter;
begin
  Result := TExportCsvWriter.Create(AStates, AEnums);
end;

class function TTableExportFactory.CreateActorDefWriter(const AThings: IExportThingSource;
  const AStates: IExportStateSource; const AEnums: IExportEnumNames; const AFlags: IExportFlagNames;
  const ALookups: IExportLookups): IExportActorDefWriter;
begin
  Result := TExportActorDefWriter.Create(AThings, AStates, AEnums, AFlags, ALookups);
end;

class function TTableExportFactory.CreateWeaponDefWriter(AGame: TExportGame;
  const AWeapons: IExportWeaponSource; const AStates: IExportStateSource; const AEnums: IExportEnumNames;
  const AFlags: IExportFlagNames): IExportWeaponDefWriter;
begin
  Result := TExportWeaponDefWriter.Create(TExportProfiles.ForGame(AGame), AWeapons, AStates, AEnums, AFlags);
end;

class function TTableExportFactory.CreateStateOwnersWriter(const AStates: IExportStateSource;
  const ALookups: IExportLookups): IExportStateOwnersWriter;
begin
  Result := TExportStateOwnersWriter.Create(AStates, ALookups);
end;

class function TTableExportFactory.CreatePascalWriter(AGame: TExportGame; const AThings,
  ABuiltInThings: IExportThingSource; const AStates: IExportStateSource; const AEnums: IExportEnumNames;
  const AFlags: IExportFlagNames; const ALookups: IExportLookups): IExportPascalWriter;
begin
  Result := TExportPascalWriter.Create(TExportProfiles.ForGame(AGame), AThings, ABuiltInThings, AStates,
    AEnums, AFlags, ALookups);
end;

class function TTableExportFactory.CreateDataTool(const AThings: IExportThingSource;
  const AStates: IExportStateSource; const ASounds: IExportSoundSource; const AActions: IExportActionCheck;
  const AFiles: IExportDataFiles): IExportDataTool;
begin
  Result := TExportDataTool.Create(AThings, AStates, ASounds, AActions, AFiles);
end;

class function TTableExportFactory.CreateDataTool(const AThings: IExportThingSource;
  const AStates: IExportStateSource; const ASounds: IExportSoundSource; const AActions: IExportActionCheck;
  const AFiles: IExportDataFiles; const AEnums: IExportEnumNames): IExportDataTool;
begin
  Result := TExportDataTool.Create(AThings, AStates, ASounds, AActions, AFiles, AEnums);
end;

class function TTableExportFactory.CreateInfoDataWriter(AGame: TExportGame; const AThings: IExportThingSource;
  const AStates: IExportStateSource; const ASounds: IExportSoundSource): IExportInfoDataWriter;
begin
  Result := TExportInfoDataWriter.Create(TExportProfiles.ForGame(AGame), TExportInfoDataProfiles.ForGame(AGame),
    AThings, AStates, ASounds);
end;

class function TTableExportFactory.CreateInfoDataWriter(AGame: TExportGame; const AThings: IExportThingSource;
  const AStates: IExportStateSource; const ASounds: IExportSoundSource;
  const AEnums: IExportEnumNames): IExportInfoDataWriter;
begin
  Result := TExportInfoDataWriter.Create(TExportProfiles.ForGame(AGame), TExportInfoDataProfiles.ForGame(AGame),
    AThings, AStates, ASounds, AEnums);
end;

end.
