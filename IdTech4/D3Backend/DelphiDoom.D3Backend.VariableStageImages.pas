{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the variable images of the stages              }
{                                                                              }
{  ID3BackendVariableStageImages on the images of the subview stages, the      }
{  cinematics of the stages and the images of globalImages that                }
{  RB_BindVariableStageImage binds. Written for the repository.                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.VariableStageImages;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.D3Backend.Image.Intf,
  DelphiDoom.D3Backend.CopyImage.Intf,
  DelphiDoom.D3Backend.Material.Intf,
  DelphiDoom.D3Backend.Cinematic.Intf,
  DelphiDoom.D3Backend.Cinematics.Intf,
  DelphiDoom.D3Backend.DynamicStageImages.Intf,
  DelphiDoom.D3Backend.VariableStageImages.Intf;

type
  /// <summary>
  ///   The variable images of the stages: the subview stages from the images the captures left, the cinematics from
  ///   the cinematics given (nil: no stage has one), _default, _black and _cinematic
  /// </summary>
  TD3VariableStageImages = class(TInterfacedObject, ID3BackendVariableStageImages)
  strict private
    FDynamicStages: ID3BackendDynamicStageImages;
    FCinematics: ID3BackendCinematics;
    FDefaultImage: ID3BackendImage;
    FBlackImage: ID3BackendImage;
    FCinematicImage: ID3BackendCopyImage;
  public
    /// <summary>
    ///   EArgumentNilException if ADynamicStages, ADefaultImage, ABlackImage or ACinematicImage is nil; ACinematics
    ///   may be nil
    /// </summary>
    constructor Create(const ADynamicStages: ID3BackendDynamicStageImages; const ACinematics: ID3BackendCinematics;
      const ADefaultImage, ABlackImage: ID3BackendImage; const ACinematicImage: ID3BackendCopyImage);
    /// <summary>The image the captures left in the stage</summary>
    function DynamicStageImage(const AMaterial: ID3BackendMaterial; const AStageIndex: Integer): ID3BackendImage;
    /// <summary>The cinematic of the stage, nil without cinematics or without one for the stage</summary>
    function Cinematic(const AMaterial: ID3BackendMaterial; const AStageIndex: Integer): ID3BackendCinematic;
    /// <summary>_default</summary>
    function DefaultImage: ID3BackendImage;
    /// <summary>_black</summary>
    function BlackImage: ID3BackendImage;
    /// <summary>_cinematic</summary>
    function CinematicImage: ID3BackendCopyImage;
  end;

implementation

uses
  System.SysUtils;

resourcestring
  SVariableStagesNil = 'The variable images of the stages need the images of the subview stages';
  SVariableDefaultNil = 'The variable images of the stages need _default';
  SVariableBlackNil = 'The variable images of the stages need _black';
  SVariableCinematicNil = 'The variable images of the stages need _cinematic';

{ TD3VariableStageImages }

constructor TD3VariableStageImages.Create(const ADynamicStages: ID3BackendDynamicStageImages;
  const ACinematics: ID3BackendCinematics; const ADefaultImage, ABlackImage: ID3BackendImage;
  const ACinematicImage: ID3BackendCopyImage);
begin
  inherited Create;
  if not Assigned(ADynamicStages) then
    raise EArgumentNilException.Create(SVariableStagesNil);
  if not Assigned(ADefaultImage) then
    raise EArgumentNilException.Create(SVariableDefaultNil);
  if not Assigned(ABlackImage) then
    raise EArgumentNilException.Create(SVariableBlackNil);
  if not Assigned(ACinematicImage) then
    raise EArgumentNilException.Create(SVariableCinematicNil);
  FDynamicStages := ADynamicStages;
  FCinematics := ACinematics;
  FDefaultImage := ADefaultImage;
  FBlackImage := ABlackImage;
  FCinematicImage := ACinematicImage;
end;

function TD3VariableStageImages.DynamicStageImage(const AMaterial: ID3BackendMaterial;
  const AStageIndex: Integer): ID3BackendImage;
begin
  Result := FDynamicStages.StageImage(AMaterial, AStageIndex);
end;

function TD3VariableStageImages.Cinematic(const AMaterial: ID3BackendMaterial;
  const AStageIndex: Integer): ID3BackendCinematic;
begin
  if Assigned(FCinematics) then
    Result := FCinematics.CinematicOf(AMaterial, AStageIndex)
  else
    Result := nil;
end;

function TD3VariableStageImages.DefaultImage: ID3BackendImage;
begin
  Result := FDefaultImage;
end;

function TD3VariableStageImages.BlackImage: ID3BackendImage;
begin
  Result := FBlackImage;
end;

function TD3VariableStageImages.CinematicImage: ID3BackendCopyImage;
begin
  Result := FCinematicImage;
end;

end.
