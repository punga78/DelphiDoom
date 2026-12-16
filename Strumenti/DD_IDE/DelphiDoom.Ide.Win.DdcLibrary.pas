{******************************************************************************}
{                                                                              }
{  DD_IDE: the ddc_*.dll of the games for the ide library                      }
{  Copyright (C) 2016-2022 by Jim Valavanis (original DD_IDE)                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Ide.Win.DdcLibrary;

interface

uses
  System.SysUtils,
  DelphiDoom.Ide.Types,
  DelphiDoom.Ide.Intf;

type
  /// <summary>
  ///   The script compiler and the lists of the compiler library of a game, which live in
  ///   ddc_doom.dll, ddc_heretic.dll, ddc_hexen.dll and ddc_strife.dll (the same ones the
  ///   command line compiler ddc.exe uses, through Framework\Scripting\Ddc\ddc_base). Between Open and Close the dll
  ///   stays loaded, so that the many calls that follow do not load it again
  ///   A game without a dll of its own asks the one of the game whose engine it runs on
  ///   (TIdeGames.CompilerGame: Radix compiles with ddc_doom.dll)
  /// </summary>
  TDdcIdeLibrary = class(TInterfacedObject, IIdeScriptCompiler, IIdeGameLibrary)
  public
    /// <summary>Compiles a script with the compiler of the game; gives false if there are errors</summary>
    function Compile(const AGame, ASource: string; out APCode, AMessages: string): Boolean;
    /// <summary>Turns the compiled code of a script back into text</summary>
    function Disassemble(const AGame, APCode: string): string;
    /// <summary>Loads the compiler library of the game and keeps it loaded until Close</summary>
    procedure Open(const AGame: string);
    /// <summary>Unloads the library that Open kept loaded</summary>
    procedure Close;
    /// <summary>Gives the lines of a kind of library data of a game; gives false if the game has none</summary>
    function TryGetLines(const AData: TIdeLibraryData; const AGame: string;
      out ALines: TArray<string>): Boolean;
    /// <summary>Gives the declarations of the functions of the units of a game; gives false if the game has none</summary>
    function TryGetUnitFunctions(const AGame: string;
      out AUnits: TArray<TIdeUnitDeclarations>): Boolean;
  end;

implementation

uses
  System.Classes,
  ddc_base,
  DelphiDoom.Ide.Games;

const
  EXPORT_PREFIXES: array[TIdeLibraryData] of string = (
    'dd_getconstants_',
    'dd_getvariables_',
    'dd_gettypes_',
    'dd_getclasses_',
    'dd_getevents_',
    'dd_getactordeffunctions_',
    'dd_getmobjinfocsv_',
    'dd_getstatescsv_',
    'dd_getspritescsv_');

{ TDdcIdeLibrary }

function TDdcIdeLibrary.Compile(const AGame, ASource: string; out APCode, AMessages: string): Boolean;
begin
  APCode := '';
  AMessages := '';
  Result := TDdcLibraryRoutines.dll_compile(TIdeGames.CompilerGame(AGame), ASource, APCode, AMessages);
end;

function TDdcIdeLibrary.Disassemble(const AGame, APCode: string): string;
begin
  Result := TDdcLibraryRoutines.dll_getdisassembly(TIdeGames.CompilerGame(AGame), APCode);
end;

procedure TDdcIdeLibrary.Open(const AGame: string);
begin
  TDdcLibraryRoutines.dll_loadlibrary(TIdeGames.CompilerGame(AGame));
end;

procedure TDdcIdeLibrary.Close;
begin
  TDdcLibraryRoutines.dll_freelibrary;
end;

function TDdcIdeLibrary.TryGetLines(const AData: TIdeLibraryData; const AGame: string;
  out ALines: TArray<string>): Boolean;
var
  LList: TStringList;
begin
  LList := TDdcLibraryRoutines.dll_getpcharfunc(TIdeGames.CompilerGame(AGame), EXPORT_PREFIXES[AData]);
  Result := Assigned(LList);
  if not Result then
  begin
    ALines := nil;
    Exit;
  end;
  try
    ALines := LList.ToStringArray;
  finally
    LList.Free;
  end;
end;

function TDdcIdeLibrary.TryGetUnitFunctions(const AGame: string;
  out AUnits: TArray<TIdeUnitDeclarations>): Boolean;
var
  LUnits: TStringList;
  LIndex: Integer;
  LDeclarations: TStringList;
begin
  LUnits := TDdcLibraryRoutines.dll_getuntisfuncdeclarations(TIdeGames.CompilerGame(AGame));
  Result := Assigned(LUnits);
  if not Result then
  begin
    AUnits := nil;
    Exit;
  end;
  try
    SetLength(AUnits, LUnits.Count);
    for LIndex := 0 to LUnits.Count - 1 do
    begin
      LDeclarations := LUnits.Objects[LIndex] as TStringList;
      AUnits[LIndex].UnitName := LUnits[LIndex];
      AUnits[LIndex].Declarations := LDeclarations.ToStringArray;
      LDeclarations.Free;
    end;
  finally
    LUnits.Free;
  end;
end;

end.
