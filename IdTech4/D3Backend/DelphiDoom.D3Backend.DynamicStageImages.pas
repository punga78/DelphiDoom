{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the images of the subview stages               }
{                                                                              }
{  Port of the image that R_RemoteRender, R_MirrorRender and R_XrayRender      }
{  (tr_subview.cpp) give to the stage before CaptureRenderToImage, of the      }
{  Doom 3 GPL Source Code. Copyright (C) 1999-2011 id Software LLC, a ZeniMax  }
{  Media company. This unit is derived from the Doom 3 GPL source code and is  }
{  therefore available under the GNU General Public License, version 3 or (at  }
{  your option) any later version, with the additional terms of the Doom 3     }
{  Source Code License (Reference\doom3\COPYING.txt: preservation of legal     }
{  notices and trademarks, no use of the licensors' names for publicity,       }
{  warranty disclaimer). The repository as a whole is GPL v2 or later.         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.DynamicStageImages;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.Generics.Collections,
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Backend.Image.Intf,
  DelphiDoom.D3Backend.Material.Intf,
  DelphiDoom.D3Backend.DynamicStageImages.Intf;

type
  /// <summary>
  ///   stage->image of the subview stages, by the name of the material and the index of the stage: written by the
  ///   captures and never cleared, as the original writes it into the shared material (a stage keeps the image of
  ///   its last capture in the frames that do not render it)
  /// </summary>
  TD3DynamicStageImages = class(TInterfacedObject, ID3BackendDynamicStageImages)
  strict private
    FScratchImage: ID3BackendImage;
    FScratchImage2: ID3BackendImage;
    FImages: TDictionary<AnsiString, ID3BackendImage>;
    class function KeyOf(const AMaterial: ID3BackendMaterial; const AStageIndex: Integer): AnsiString; static;
  public
    /// <summary>
    ///   The images on globalImages->scratchImage and scratchImage2; EArgumentNilException if one is nil
    /// </summary>
    constructor Create(const AScratchImage, AScratchImage2: ID3BackendImage);
    destructor Destroy; override;
    /// <summary>texture->image of the stage now (the last capture, else the image of the material)</summary>
    function StageImage(const AMaterial: ID3BackendMaterial; const AStageIndex: Integer): ID3BackendImage;
    /// <summary>
    ///   The image the stage takes in its capture and the copy goes into; ED3BackendException for a kind that makes
    ///   no subview (static, scratch, cube render)
    /// </summary>
    function CaptureImage(const AMaterial: ID3BackendMaterial; const AStageIndex: Integer;
      const AKind: TMaterialDynamicImage): ID3BackendImage;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.D3Backend.Types;

resourcestring
  SDynamicStageScratchNil = 'The images of the subview stages need _scratch';
  SDynamicStageScratch2Nil = 'The images of the subview stages need _scratch2';
  SDynamicStageMaterialNil = 'The image of a subview stage needs its material';
  SDynamicStageKind = 'The stage %d of %s makes no subview (dynamic image %d)';

{ TD3DynamicStageImages }

constructor TD3DynamicStageImages.Create(const AScratchImage, AScratchImage2: ID3BackendImage);
begin
  inherited Create;
  if not Assigned(AScratchImage) then
    raise EArgumentNilException.Create(SDynamicStageScratchNil);
  if not Assigned(AScratchImage2) then
    raise EArgumentNilException.Create(SDynamicStageScratch2Nil);
  FScratchImage := AScratchImage;
  FScratchImage2 := AScratchImage2;
  FImages := TDictionary<AnsiString, ID3BackendImage>.Create;
end;

destructor TD3DynamicStageImages.Destroy;
begin
  FImages.Free;
  inherited Destroy;
end;

class function TD3DynamicStageImages.KeyOf(const AMaterial: ID3BackendMaterial; const AStageIndex: Integer): AnsiString;
begin
  if not Assigned(AMaterial) then
    raise EArgumentNilException.Create(SDynamicStageMaterialNil);
  // one material for a name: its stages are shared by every surface, as in the original
  Result := AMaterial.Name + AnsiChar('#') + AnsiString(IntToStr(AStageIndex));
end;

function TD3DynamicStageImages.StageImage(const AMaterial: ID3BackendMaterial;
  const AStageIndex: Integer): ID3BackendImage;
begin
  if not FImages.TryGetValue(KeyOf(AMaterial, AStageIndex), Result) then
    Result := AMaterial.StageImage(AStageIndex);
end;

function TD3DynamicStageImages.CaptureImage(const AMaterial: ID3BackendMaterial; const AStageIndex: Integer;
  const AKind: TMaterialDynamicImage): ID3BackendImage;
begin
  case AKind of
    TMaterialDynamicImage.RemoteRender:
      begin
        Result := StageImage(AMaterial, AStageIndex);
        if not Assigned(Result) then
          Result := FScratchImage;
      end;
    TMaterialDynamicImage.MirrorRender:
      Result := FScratchImage;
    TMaterialDynamicImage.XRayRender:
      Result := FScratchImage2;
  else
    raise ED3BackendException.CreateFmt(SDynamicStageKind, [AStageIndex, string(AMaterial.Name), Ord(AKind)]);
  end;
  FImages.AddOrSetValue(KeyOf(AMaterial, AStageIndex), Result);
end;

end.
