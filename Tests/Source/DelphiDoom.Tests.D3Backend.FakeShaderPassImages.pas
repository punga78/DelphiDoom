{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the images of the shader passes   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.FakeShaderPassImages;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.Classes,
  System.Generics.Collections,
  DelphiDoom.D3Backend.Image.Intf,
  DelphiDoom.D3Backend.ShaderPassImages.Intf;

type
  /// <summary>
  ///   ID3BackendShaderPassImages for the tests: the images are those of the scenario with the names of globalImages
  ///   (_scratch, _scratch2, _fog, _fogEnter), asked when they are used; the copy of _currentRender writes the line
  ///   that the stub of idImage::CopyFramebuffer of harness_shaderpasses.cpp writes, and the upload size is the one
  ///   given (the copy itself is slice 4)
  /// </summary>
  TTestD3BackendShaderPassImages = class(TInterfacedObject, ID3BackendShaderPassImages)
  strict private
    FLines: TStrings;
    FImages: TDictionary<AnsiString, ID3BackendImage>;
    FUploadWidth: Integer;
    FUploadHeight: Integer;
    function Image(const AName: AnsiString): ID3BackendImage;
  public
    /// <summary>The lines and the images are not owned</summary>
    constructor Create(const ALines: TStrings; const AImages: TDictionary<AnsiString, ID3BackendImage>);
    /// <summary>_scratch</summary>
    function ScratchImage: ID3BackendImage;
    /// <summary>_scratch2</summary>
    function ScratchImage2: ID3BackendImage;
    /// <summary>_fog</summary>
    function FogImage: ID3BackendImage;
    /// <summary>_fogEnter</summary>
    function FogEnterImage: ID3BackendImage;
    /// <summary>COPYFRAMEBUFFER _currentRender x y w h 1</summary>
    procedure CopyCurrentRender(const AX, AY, AWidth, AHeight: Integer);
    /// <summary>The upload width given</summary>
    function CurrentRenderUploadWidth: Integer;
    /// <summary>The upload height given</summary>
    function CurrentRenderUploadHeight: Integer;
    /// <summary>Sets the upload size of _currentRender</summary>
    procedure SetUpload(const AWidth, AHeight: Integer);
  end;

implementation

uses
  System.SysUtils;

{ TTestD3BackendShaderPassImages }

constructor TTestD3BackendShaderPassImages.Create(const ALines: TStrings;
  const AImages: TDictionary<AnsiString, ID3BackendImage>);
begin
  inherited Create;
  FLines := ALines;
  FImages := AImages;
end;

function TTestD3BackendShaderPassImages.Image(const AName: AnsiString): ID3BackendImage;
begin
  if not FImages.TryGetValue(AName, Result) then
    Result := nil;
end;

function TTestD3BackendShaderPassImages.ScratchImage: ID3BackendImage;
begin
  Result := Image('_scratch');
end;

function TTestD3BackendShaderPassImages.ScratchImage2: ID3BackendImage;
begin
  Result := Image('_scratch2');
end;

function TTestD3BackendShaderPassImages.FogImage: ID3BackendImage;
begin
  Result := Image('_fog');
end;

function TTestD3BackendShaderPassImages.FogEnterImage: ID3BackendImage;
begin
  Result := Image('_fogEnter');
end;

procedure TTestD3BackendShaderPassImages.CopyCurrentRender(const AX, AY, AWidth, AHeight: Integer);
begin
  FLines.Add(Format('COPYFRAMEBUFFER _currentRender %d %d %d %d 1', [AX, AY, AWidth, AHeight]));
end;

function TTestD3BackendShaderPassImages.CurrentRenderUploadWidth: Integer;
begin
  Result := FUploadWidth;
end;

function TTestD3BackendShaderPassImages.CurrentRenderUploadHeight: Integer;
begin
  Result := FUploadHeight;
end;

procedure TTestD3BackendShaderPassImages.SetUpload(const AWidth, AHeight: Integer);
begin
  FUploadWidth := AWidth;
  FUploadHeight := AHeight;
end;

end.
