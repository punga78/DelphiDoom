{******************************************************************************}
{                                                                              }
{  DelphiDoom: speed library - the files of the 3D models                      }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom, GLSpeed)     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Speed.FileSource.Intf;

{$I DelphiDoom.Speed.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Speed.Intf;

type
  /// <summary>
  ///   The files of the 3D models as the game has them after the translation: the I3D models inside
  ///   SPEEDH.JCL, the correction files (name.txt) and the textures of the cars in the data folder
  /// </summary>
  ISpeedFileSource = interface
    ['{2F7C9B14-6A3E-4D85-B0C1-8E5D47A9F362}']
    /// <summary>
    ///   The bytes of a file: from the container when it has one with this name, otherwise from the folder
    ///   MODELS beside it. False, with nil bytes, when there is none
    /// </summary>
    function TryRead(const AName: string; out ABytes: TBytes): Boolean;
    /// <summary>The PNG textures of the data folder (TEXTURES\), nil when the folder has none</summary>
    function Textures: ISpeedTextureSource;
  end;

implementation

end.
