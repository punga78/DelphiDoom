{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the cinematics of the stages (contract)        }
{                                                                              }
{  Where the cinematics of the stages come from (texture->cinematic, made by   }
{  the parse of the material in the original). Slice 8 of                      }
{  docs\DOOM3_BACKEND_ARB2.md. Written for the repository.                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.Cinematics.Intf;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.D3Backend.Material.Intf,
  DelphiDoom.D3Backend.Cinematic.Intf;

type
  /// <summary>texture->cinematic of the stages: one object for a stage, kept between the frames</summary>
  ID3BackendCinematics = interface
    ['{B7E05A91-2C36-4F48-9D1A-83F6C4E20B7D}']
    /// <summary>The cinematic of the stage of the material; nil if there is none</summary>
    function CinematicOf(const AMaterial: ID3BackendMaterial; const AStageIndex: Integer): ID3BackendCinematic;
  end;

implementation

end.
