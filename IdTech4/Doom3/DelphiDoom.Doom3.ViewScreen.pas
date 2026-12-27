{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - the screen of the view of the player  }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.ViewScreen;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.D3Render.GuiModel, DelphiDoom.D3Game.ViewScreen.Intf,
  DelphiDoom.Doom3.GuiMaterials;

type
  /// <summary>
  ///   The renderSystem of idPlayerView (ID3ViewScreen): SetColor4 and DrawStretchPic into the gui model of the hud
  ///   (tr.guiModel, the one the hud and the cursor draw into), with the material found by name in the materials of
  ///   the guis; it counts the pictures by material for the summary of <c>Doom3 -headless</c>. The model and the
  ///   materials are not owned and must outlive the screen
  /// </summary>
  TD3ViewScreen = class(TInterfacedObject, ID3ViewScreen)
  strict private
    FModel: TD3GuiModel;
    FMaterials: TD3GuiMaterials;
    FPictures: TDictionary<AnsiString, Integer>;
    FTotal: Integer;
  public
    /// <summary>EArgumentNilException when the model or the materials are nil</summary>
    constructor Create(const AModel: TD3GuiModel; const AMaterials: TD3GuiMaterials);
    destructor Destroy; override;
    /// <summary>renderSystem-&gt;SetColor4: the colour of the model</summary>
    procedure SetColor4(const ARed, AGreen, ABlue, AAlpha: Single);
    /// <summary>
    ///   renderSystem-&gt;DrawStretchPic: the picture in the model (nothing is drawn for a material the guis do not
    ///   have, as the model with no material), counted in any case
    /// </summary>
    procedure DrawStretchPic(const AX, AY, AW, AH, AS1, AT1, AS2, AT2: Single; const AMaterialName: AnsiString);
    /// <summary>The pictures drawn with a material</summary>
    function Pictures(const AMaterialName: AnsiString): Integer;
    /// <summary>All the pictures drawn</summary>
    property Total: Integer read FTotal;
  end;

implementation

uses
  System.SysUtils;

constructor TD3ViewScreen.Create(const AModel: TD3GuiModel; const AMaterials: TD3GuiMaterials);
begin
  inherited Create;
  if not Assigned(AModel) then
    raise EArgumentNilException.Create('AModel');
  if not Assigned(AMaterials) then
    raise EArgumentNilException.Create('AMaterials');
  FModel := AModel;
  FMaterials := AMaterials;
  FPictures := TDictionary<AnsiString, Integer>.Create;
end;

destructor TD3ViewScreen.Destroy;
begin
  FPictures.Free;
  inherited Destroy;
end;

procedure TD3ViewScreen.SetColor4(const ARed, AGreen, ABlue, AAlpha: Single);
begin
  FModel.SetColor(ARed, AGreen, ABlue, AAlpha);
end;

procedure TD3ViewScreen.DrawStretchPic(const AX, AY, AW, AH, AS1, AT1, AS2, AT2: Single;
  const AMaterialName: AnsiString);
var
  LCount: Integer;
begin
  FModel.DrawStretchPic(AX, AY, AW, AH, AS1, AT1, AS2, AT2, FMaterials.FindMaterial(AMaterialName));
  if not FPictures.TryGetValue(AMaterialName, LCount) then
    LCount := 0;
  FPictures.AddOrSetValue(AMaterialName, LCount + 1);
  Inc(FTotal);
end;

function TD3ViewScreen.Pictures(const AMaterialName: AnsiString): Integer;
begin
  if not FPictures.TryGetValue(AMaterialName, Result) then
    Result := 0;
end;

end.
