{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the cinematic of a stage (contract)            }
{                                                                              }
{  What RB_BindVariableStageImage asks of idCinematic: the frame of a time     }
{  (cinData_t of ImageForTime), and where the cinematics of the stages come    }
{  from (texture->cinematic, made by the parse of the material in the          }
{  original). Slice 8 of docs\DOOM3_BACKEND_ARB2.md. Written for the           }
{  repository.                                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.Cinematic.Intf;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.D3Backend.Material.Intf;

type
  /// <summary>
  ///   cinData_t: the frame of a cinematic, Width x Height RGBA pixels (six faces of a cube one under the other when
  ///   Height is Width * 6); Pixels nil when the cinematic has no image (cin.image NULL: the stage binds _black)
  /// </summary>
  TD3BackendCinematicFrame = record
    Width: Integer;
    Height: Integer;
    Pixels: TBytes;
  end;

  /// <summary>idCinematic as the backend reads it</summary>
  ID3BackendCinematic = interface
    ['{4D8B2F63-0A71-4C95-B3E8-6E1D9C27F504}']
    /// <summary>idCinematic::ImageForTime: the frame shown at AMilliseconds</summary>
    function ImageForTime(const AMilliseconds: Integer): TD3BackendCinematicFrame;
  end;

  /// <summary>texture->cinematic of the stages: one object for a stage, kept between the frames</summary>
  ID3BackendCinematics = interface
    ['{B7E05A91-2C36-4F48-9D1A-83F6C4E20B7D}']
    /// <summary>The cinematic of the stage of the material; nil if there is none</summary>
    function CinematicOf(const AMaterial: ID3BackendMaterial; const AStageIndex: Integer): ID3BackendCinematic;
  end;

implementation

end.
