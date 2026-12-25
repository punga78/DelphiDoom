{******************************************************************************}
{                                                                              }
{  DelphiDoom: speed library - how the 3D model of a thing looks               }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom, GLSpeed)     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Speed.ModelAppearances.Intf;

{$I DelphiDoom.Speed.inc}

interface

uses
  DelphiDoom.Speed.Types;

type
  /// <summary>How the model of a thing looks in a frame: the tires and the livery of a car</summary>
  ISpeedModelAppearances = interface
    ['{9A4E1C57-3B28-4F6D-8E07-C51D2B9A6F43}']
    /// <summary>
    ///   The appearance of the thing AThing (a mobj_t of the engine). False when the thing is not a car of
    ///   the race: the model is drawn as it is
    /// </summary>
    function TryGet(const AThing: Pointer; out AAppearance: TSpeedModelAppearance): Boolean;
  end;

implementation

end.
