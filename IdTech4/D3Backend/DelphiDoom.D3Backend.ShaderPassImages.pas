{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the images of the shader passes                }
{                                                                              }
{  ID3BackendShaderPassImages on the images of globalImages: the copy of the   }
{  view in _currentRender is idImage::CopyFramebuffer with the oversized       }
{  buffer, and its upload size is the one the copy left (slice 8 of            }
{  docs\DOOM3_BACKEND_ARB2.md). Written for the repository.                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.ShaderPassImages;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.D3Backend.Image.Intf,
  DelphiDoom.D3Backend.CopyImage.Intf,
  DelphiDoom.D3Backend.DynamicImageSettings.Intf,
  DelphiDoom.D3Backend.ShaderPassImages.Intf;

type
  /// <summary>
  ///   scratchImage, scratchImage2, fogImage, fogEnterImage and currentRenderImage of globalImages for the passes
  ///   after the light loop
  /// </summary>
  TD3ShaderPassImages = class(TInterfacedObject, ID3BackendShaderPassImages)
  strict private
    FScratchImage: ID3BackendImage;
    FScratchImage2: ID3BackendImage;
    FFogImage: ID3BackendImage;
    FFogEnterImage: ID3BackendImage;
    FCurrentRenderImage: ID3BackendCopyImage;
    FSettings: ID3DynamicImageSettings;
  public
    /// <summary>EArgumentNilException if an image or the settings are nil</summary>
    constructor Create(const AScratchImage, AScratchImage2, AFogImage, AFogEnterImage: ID3BackendImage;
      const ACurrentRenderImage: ID3BackendCopyImage; const ASettings: ID3DynamicImageSettings);
    /// <summary>_scratch</summary>
    function ScratchImage: ID3BackendImage;
    /// <summary>_scratch2</summary>
    function ScratchImage2: ID3BackendImage;
    /// <summary>_fog</summary>
    function FogImage: ID3BackendImage;
    /// <summary>_fogEnter</summary>
    function FogEnterImage: ID3BackendImage;
    /// <summary>
    ///   currentRenderImage->CopyFramebuffer(AX, AY, AWidth, AHeight, true), g_lowresFullscreenFX read now
    /// </summary>
    procedure CopyCurrentRender(const AX, AY, AWidth, AHeight: Integer);
    /// <summary>The upload width of _currentRender now</summary>
    function CurrentRenderUploadWidth: Integer;
    /// <summary>The upload height of _currentRender now</summary>
    function CurrentRenderUploadHeight: Integer;
  end;

implementation

uses
  System.SysUtils;

resourcestring
  SShaderImagesScratchNil = 'The images of the shader passes need _scratch';
  SShaderImagesScratch2Nil = 'The images of the shader passes need _scratch2';
  SShaderImagesFogNil = 'The images of the shader passes need _fog';
  SShaderImagesFogEnterNil = 'The images of the shader passes need _fogEnter';
  SShaderImagesCurrentRenderNil = 'The images of the shader passes need _currentRender';
  SShaderImagesSettingsNil = 'The images of the shader passes need the settings of the copies';

{ TD3ShaderPassImages }

constructor TD3ShaderPassImages.Create(const AScratchImage, AScratchImage2, AFogImage,
  AFogEnterImage: ID3BackendImage; const ACurrentRenderImage: ID3BackendCopyImage;
  const ASettings: ID3DynamicImageSettings);
begin
  inherited Create;
  if not Assigned(AScratchImage) then
    raise EArgumentNilException.Create(SShaderImagesScratchNil);
  if not Assigned(AScratchImage2) then
    raise EArgumentNilException.Create(SShaderImagesScratch2Nil);
  if not Assigned(AFogImage) then
    raise EArgumentNilException.Create(SShaderImagesFogNil);
  if not Assigned(AFogEnterImage) then
    raise EArgumentNilException.Create(SShaderImagesFogEnterNil);
  if not Assigned(ACurrentRenderImage) then
    raise EArgumentNilException.Create(SShaderImagesCurrentRenderNil);
  if not Assigned(ASettings) then
    raise EArgumentNilException.Create(SShaderImagesSettingsNil);
  FScratchImage := AScratchImage;
  FScratchImage2 := AScratchImage2;
  FFogImage := AFogImage;
  FFogEnterImage := AFogEnterImage;
  FCurrentRenderImage := ACurrentRenderImage;
  FSettings := ASettings;
end;

function TD3ShaderPassImages.ScratchImage: ID3BackendImage;
begin
  Result := FScratchImage;
end;

function TD3ShaderPassImages.ScratchImage2: ID3BackendImage;
begin
  Result := FScratchImage2;
end;

function TD3ShaderPassImages.FogImage: ID3BackendImage;
begin
  Result := FFogImage;
end;

function TD3ShaderPassImages.FogEnterImage: ID3BackendImage;
begin
  Result := FFogEnterImage;
end;

procedure TD3ShaderPassImages.CopyCurrentRender(const AX, AY, AWidth, AHeight: Integer);
begin
  FCurrentRenderImage.CopyFramebuffer(AX, AY, AWidth, AHeight, True, FSettings.LowResFullscreenFx);
end;

function TD3ShaderPassImages.CurrentRenderUploadWidth: Integer;
begin
  Result := FCurrentRenderImage.GetUploadWidth;
end;

function TD3ShaderPassImages.CurrentRenderUploadHeight: Integer;
begin
  Result := FCurrentRenderImage.GetUploadHeight;
end;

end.
