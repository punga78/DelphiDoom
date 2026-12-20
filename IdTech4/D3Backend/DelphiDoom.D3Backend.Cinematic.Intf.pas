{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the cinematic of a stage (contract)            }
{                                                                              }
{  What RB_BindVariableStageImage asks of idCinematic: the frame of a time     }
{  (cinData_t of ImageForTime). Slice 8 of docs\DOOM3_BACKEND_ARB2.md.         }
{  Written for the repository.                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.Cinematic.Intf;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.D3Backend.Cinematic.Types;

type
  /// <summary>idCinematic as the backend reads it</summary>
  ID3BackendCinematic = interface
    ['{4D8B2F63-0A71-4C95-B3E8-6E1D9C27F504}']
    /// <summary>idCinematic::ImageForTime: the frame shown at AMilliseconds</summary>
    function ImageForTime(const AMilliseconds: Integer): TD3BackendCinematicFrame;
  end;

implementation

end.
