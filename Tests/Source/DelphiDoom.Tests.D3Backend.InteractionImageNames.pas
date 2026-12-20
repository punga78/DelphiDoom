{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the images of a scenario of the   }
{  interactions                                                                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.InteractionImageNames;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.Classes,
  System.Generics.Collections,
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Backend.Image.Intf,
  DelphiDoom.D3Backend.ImageResolver.Intf,
  DelphiDoom.D3Backend.InteractionImages.Intf,
  DelphiDoom.D3Backend.Factory;

type
  /// <summary>
  ///   The images of the materials (ID3BackendImageResolver) and of globalImages (ID3BackendInteractionImages) of a
  ///   scenario of the interactions, made by a factory once for every name and kind: the same instance for a stage
  ///   whose map is _black and for globalImages->blackImage, as idImageManager gives them. Every image has a name of
  ///   the scenario (img&lt;N&gt; for a name with characters the scenario cannot hold, the names of globalImages as
  ///   they are) and the texture number N, from 100; the image lines are kept
  /// </summary>
  TTestD3BackendInteractionImageNames = class(TInterfacedObject, ID3BackendImageResolver, ID3BackendInteractionImages)
  strict private
    FFactory: TD3BackendFactory;
    FImages: TDictionary<AnsiString, ID3BackendImage>;
    FNames: TDictionary<Pointer, string>;
    FLines: TStringList;
    function Named(const AName: AnsiString; const ACube: Boolean): ID3BackendImage;
  public
    /// <summary>The images are made by AFactory (not owned)</summary>
    constructor Create(const AFactory: TD3BackendFactory);
    destructor Destroy; override;
    /// <summary>The image of the name and kind, made the first time</summary>
    function ResolveImage(const AImage: TMaterialImageReference): ID3BackendImage;
    /// <summary>The name of an image in the scenario; '-' for nil</summary>
    function NameOf(const AImage: ID3BackendImage): string;
    /// <summary>_normalCubeMap (a cube map)</summary>
    function NormalCubeMap: ID3BackendImage;
    /// <summary>_ambient (a cube map)</summary>
    function AmbientNormalMap: ID3BackendImage;
    /// <summary>_specularTable</summary>
    function SpecularTable: ID3BackendImage;
    /// <summary>_specular2DTable</summary>
    function Specular2DTable: ID3BackendImage;
    /// <summary>_black</summary>
    function BlackImage: ID3BackendImage;
    /// <summary>_flat</summary>
    function FlatNormalMap: ID3BackendImage;
    /// <summary>The image lines of the scenario (image, then a comment with the name of the material)</summary>
    property Lines: TStringList read FLines;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.D3Backend.Types;

const
  SNoName = 'immagine senza nome: %s';
  FIRST_TEXTURE = 100;
  // the names that RB_ARB2_CreateDrawInteractions and RB_SubmittInteraction read from globalImages: the driver finds
  // them by these names
  GLOBAL_IMAGE_NAMES: array[0..5] of AnsiString = ('_normalCubeMap', '_ambient', '_specularTable', '_specular2DTable',
    '_black', '_flat');

{ TTestD3BackendInteractionImageNames }

constructor TTestD3BackendInteractionImageNames.Create(const AFactory: TD3BackendFactory);
begin
  inherited Create;
  FFactory := AFactory;
  FImages := TDictionary<AnsiString, ID3BackendImage>.Create;
  FNames := TDictionary<Pointer, string>.Create;
  FLines := TStringList.Create;
end;

destructor TTestD3BackendInteractionImageNames.Destroy;
begin
  FLines.Free;
  FNames.Free;
  FImages.Free;
  inherited Destroy;
end;

function TTestD3BackendInteractionImageNames.Named(const AName: AnsiString; const ACube: Boolean): ID3BackendImage;
var
  LKey: AnsiString;
  LTexture: Integer;
  LType: TD3TextureType;
  LName: string;
  LGlobal: AnsiString;
begin
  if ACube then
  begin
    LKey := 'cube:' + AName;
    LType := TD3TextureType.Cubic;
  end
  else
  begin
    LKey := AName;
    LType := TD3TextureType.Texture2D;
  end;
  if FImages.TryGetValue(LKey, Result) then
    Exit;
  LTexture := FIRST_TEXTURE + FImages.Count;
  LName := Format('img%d', [LTexture]);
  // the two cube maps of globalImages first, the four 2D images after them
  for LGlobal in GLOBAL_IMAGE_NAMES do
    if (AName = LGlobal) and (ACube = ((LGlobal = GLOBAL_IMAGE_NAMES[0]) or (LGlobal = GLOBAL_IMAGE_NAMES[1]))) then
      LName := string(AName);
  Result := FFactory.CreateImage(AnsiString(LName), LType, Cardinal(LTexture));
  FImages.Add(LKey, Result);
  FNames.Add(Pointer(Result), LName);
  FLines.Add(Format('image %s %d %d', [LName, Ord(LType), LTexture]));
  FLines.Add(Format('# %s = %s', [LName, string(LKey)]));
end;

function TTestD3BackendInteractionImageNames.ResolveImage(const AImage: TMaterialImageReference): ID3BackendImage;
begin
  Result := Named(AImage.Name, AImage.CubeMap <> TMaterialCubeMap.Flat2D);
end;

function TTestD3BackendInteractionImageNames.NameOf(const AImage: ID3BackendImage): string;
begin
  if not Assigned(AImage) then
    Exit('-');
  if not FNames.TryGetValue(Pointer(AImage), Result) then
    raise Exception.CreateFmt(SNoName, [string(AImage.Name)]);
end;

function TTestD3BackendInteractionImageNames.NormalCubeMap: ID3BackendImage;
begin
  Result := Named('_normalCubeMap', True);
end;

function TTestD3BackendInteractionImageNames.AmbientNormalMap: ID3BackendImage;
begin
  Result := Named('_ambient', True);
end;

function TTestD3BackendInteractionImageNames.SpecularTable: ID3BackendImage;
begin
  Result := Named('_specularTable', False);
end;

function TTestD3BackendInteractionImageNames.Specular2DTable: ID3BackendImage;
begin
  Result := Named('_specular2DTable', False);
end;

function TTestD3BackendInteractionImageNames.BlackImage: ID3BackendImage;
begin
  Result := Named('_black', False);
end;

function TTestD3BackendInteractionImageNames.FlatNormalMap: ID3BackendImage;
begin
  Result := Named('_flat', False);
end;

end.
