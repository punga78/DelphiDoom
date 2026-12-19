{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - the materials of the guis             }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.GuiMaterials;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.Gui.Material.Intf;

type
  /// <summary>
  ///   declManager->FindMaterial for the guis: one TD3GuiMaterial per name, the case ignored as the declarations do,
  ///   so a name always gives the same object (the gui model breaks a surface when the material object changes, as
  ///   the original compares the pointers). The declaration is not parsed: the gui only needs the identity and the
  ///   name. The lookup keeps the materials alive
  /// </summary>
  TD3GuiMaterials = class(TInterfacedObject, IGuiMaterialLookup)
  strict private
    FMaterials: TDictionary<AnsiString, IGuiMaterial>;
  public
    /// <summary>No material yet</summary>
    constructor Create;
    /// <summary>Lets the materials go</summary>
    destructor Destroy; override;
    /// <summary>The material of that name, made the first time; never nil</summary>
    function FindMaterial(const AName: AnsiString): IGuiMaterial;
    /// <summary>The number of distinct materials asked so far</summary>
    function Count: Integer;
  end;

implementation

uses
  System.AnsiStrings, DelphiDoom.Doom3.GuiMaterial;

{ TD3GuiMaterials }

constructor TD3GuiMaterials.Create;
begin
  inherited Create;
  FMaterials := TDictionary<AnsiString, IGuiMaterial>.Create;
end;

destructor TD3GuiMaterials.Destroy;
begin
  FMaterials.Free;
  inherited Destroy;
end;

function TD3GuiMaterials.FindMaterial(const AName: AnsiString): IGuiMaterial;
var
  LKey: AnsiString;
begin
  LKey := System.AnsiStrings.LowerCase(AName);
  if not FMaterials.TryGetValue(LKey, Result) then
  begin
    Result := TD3GuiMaterial.Create(AName);
    FMaterials.Add(LKey, Result);
  end;
end;

function TD3GuiMaterials.Count: Integer;
begin
  Result := FMaterials.Count;
end;

end.
