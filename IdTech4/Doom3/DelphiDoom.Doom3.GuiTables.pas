{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - the tables of the guis                }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.GuiTables;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.Decl.Intf, DelphiDoom.Decl.Table, DelphiDoom.Gui.Regs.Intf;

type
  /// <summary>
  ///   The tables a gui expression names (<c>pdinout[ time * 0.001 ]</c>): declManager->FindType( DECL_TABLE, name,
  ///   false ) and idDeclTable::TableLookup on the declarations of the game. The index is the declaration index
  ///   (idDecl::Index), as the original keeps it in the register
  /// </summary>
  TD3GuiTables = class(TInterfacedObject, IGuiTables)
  strict private
    FFinder: IDeclFinder;
    FTables: TDictionary<Integer, IDeclTable>;
  public
    /// <summary>EArgumentNilException when the finder is nil</summary>
    constructor Create(const AFinder: IDeclFinder);
    /// <summary>Lets the tables go</summary>
    destructor Destroy; override;
    /// <summary>The index of the table of that name; false if there is no table declaration of that name</summary>
    function FindTable(const AName: AnsiString; out AIndex: Integer): Boolean;
    /// <summary>TableLookup of the table found with that index; 0 for an index never found</summary>
    function Lookup(const AIndex: Integer; const AValue: Single): Single;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Decl.Types;

{ TD3GuiTables }

constructor TD3GuiTables.Create(const AFinder: IDeclFinder);
begin
  inherited Create;
  if not Assigned(AFinder) then
    raise EArgumentNilException.Create('AFinder');
  FFinder := AFinder;
  FTables := TDictionary<Integer, IDeclTable>.Create;
end;

destructor TD3GuiTables.Destroy;
begin
  FTables.Free;
  inherited Destroy;
end;

function TD3GuiTables.FindTable(const AName: AnsiString; out AIndex: Integer): Boolean;
var
  LDecl: IDecl;
  LTable: IDeclTable;
begin
  AIndex := -1;
  LDecl := FFinder.FindType(DECL_TABLE, AName, False);
  Result := Supports(LDecl, IDeclTable, LTable);
  if not Result then
    Exit;
  AIndex := LDecl.GetIndex;
  FTables.AddOrSetValue(AIndex, LTable);
end;

function TD3GuiTables.Lookup(const AIndex: Integer; const AValue: Single): Single;
var
  LTable: IDeclTable;
begin
  if FTables.TryGetValue(AIndex, LTable) then
    Result := LTable.TableLookup(AValue)
  else
    Result := 0;
end;

end.
