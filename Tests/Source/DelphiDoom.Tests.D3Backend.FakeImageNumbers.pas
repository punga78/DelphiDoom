{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the images by number              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.FakeImageNumbers;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.Classes,
  System.Generics.Collections,
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Backend.Image.Intf,
  DelphiDoom.D3Backend.ImageResolver.Intf,
  DelphiDoom.D3Backend.Factory;

type
  /// <summary>
  ///   ID3BackendImageResolver for the tests: every new name (and kind: 2D or cube) is an image of the factory named
  ///   img&lt;N&gt; with the texture number N, from 100 (the image names have spaces: the scenarios name them by
  ///   number); the lines of the images for a scenario of the parity harness are kept
  /// </summary>
  TTestD3BackendImageNumbers = class(TInterfacedObject, ID3BackendImageResolver)
  strict private
    FFactory: TD3BackendFactory;
    FImages: TDictionary<AnsiString, ID3BackendImage>;
    FLines: TStringList;
  public
    /// <summary>The images are made by AFactory (not owned)</summary>
    constructor Create(const AFactory: TD3BackendFactory);
    destructor Destroy; override;
    /// <summary>The image of the name, made the first time</summary>
    function ResolveImage(const AImage: TMaterialImageReference): ID3BackendImage;
    /// <summary>The image lines of the scenario (image, then a comment with the name)</summary>
    property Lines: TStringList read FLines;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.D3Backend.Types;

const
  FIRST_TEXTURE = 100;

{ TTestD3BackendImageNumbers }

constructor TTestD3BackendImageNumbers.Create(const AFactory: TD3BackendFactory);
begin
  inherited Create;
  FFactory := AFactory;
  FImages := TDictionary<AnsiString, ID3BackendImage>.Create;
  FLines := TStringList.Create;
end;

destructor TTestD3BackendImageNumbers.Destroy;
begin
  FLines.Free;
  FImages.Free;
  inherited Destroy;
end;

function TTestD3BackendImageNumbers.ResolveImage(const AImage: TMaterialImageReference): ID3BackendImage;
var
  LKey: AnsiString;
  LTexture: Integer;
  LType: TD3TextureType;
begin
  if AImage.CubeMap <> TMaterialCubeMap.Flat2D then
  begin
    LKey := 'cube:' + AImage.Name;
    LType := TD3TextureType.Cubic;
  end
  else
  begin
    LKey := AImage.Name;
    LType := TD3TextureType.Texture2D;
  end;
  if FImages.TryGetValue(LKey, Result) then
    Exit;
  LTexture := FIRST_TEXTURE + FImages.Count;
  Result := FFactory.CreateImage(AnsiString(Format('img%d', [LTexture])), LType, Cardinal(LTexture));
  FImages.Add(LKey, Result);
  FLines.Add(Format('image img%d %d %d', [LTexture, Ord(LType), LTexture]));
  FLines.Add(Format('# img%d = %s', [LTexture, string(LKey)]));
end;

end.
