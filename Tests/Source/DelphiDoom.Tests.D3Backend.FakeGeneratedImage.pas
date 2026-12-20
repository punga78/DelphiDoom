{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - an image that keeps its pixels    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.FakeGeneratedImage;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Backend.GeneratedImage.Intf;

type
  /// <summary>A pointer to the bytes that the fake image fills</summary>
  PTestD3Pixels = ^TBytes;

  /// <summary>
  ///   ID3GeneratedImage for the tests of the generators: the pixels of GenerateImage (the first face of a cube) go
  ///   to the bytes the test gives; MakeDefault gives no pixels
  /// </summary>
  TTestD3CapturedImage = class(TInterfacedObject, ID3GeneratedImage)
  strict private
    FTarget: PTestD3Pixels;
  public
    /// <summary>The pixels go to ATarget^</summary>
    constructor Create(const ATarget: PTestD3Pixels);
    /// <summary>Keeps a copy of the pixels</summary>
    procedure GenerateImage(const APixels: TBytes; const AWidth, AHeight: Integer;
      const AFilter: TMaterialTextureFilter; const AAllowDownSize: Boolean; const ARepeat: TMaterialTextureRepeat;
      const ADepth: TMaterialTextureDepth);
    /// <summary>Keeps a copy of the first face</summary>
    procedure GenerateCubeImage(const AFaces: array of TBytes; const ASize: Integer;
      const AFilter: TMaterialTextureFilter; const AAllowDownSize: Boolean; const ADepth: TMaterialTextureDepth);
    /// <summary>Nothing</summary>
    procedure MakeDefault;
  end;

implementation

{ TTestD3CapturedImage }

constructor TTestD3CapturedImage.Create(const ATarget: PTestD3Pixels);
begin
  inherited Create;
  FTarget := ATarget;
end;

procedure TTestD3CapturedImage.GenerateImage(const APixels: TBytes; const AWidth, AHeight: Integer;
  const AFilter: TMaterialTextureFilter; const AAllowDownSize: Boolean; const ARepeat: TMaterialTextureRepeat;
  const ADepth: TMaterialTextureDepth);
begin
  FTarget^ := Copy(APixels);
end;

procedure TTestD3CapturedImage.GenerateCubeImage(const AFaces: array of TBytes; const ASize: Integer;
  const AFilter: TMaterialTextureFilter; const AAllowDownSize: Boolean; const ADepth: TMaterialTextureDepth);
begin
  FTarget^ := Copy(AFaces[0]);
end;

procedure TTestD3CapturedImage.MakeDefault;
begin
  FTarget^ := nil;
end;

end.
