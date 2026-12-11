{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the contract that shows the end screen                 }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Endoom.Presenter.Intf;

{$I Doom32.inc}

interface

uses
  System.SysUtils,
  d_delphi;

type
  /// <summary>
  ///   What the renderer of the program does with the picture of the end screen: the software one copies
  ///   it on the screen, the OpenGL one turns it into the pixels of a texture
  /// </summary>
  IEngineEndoomPresenter = interface
    ['{A4D2E817-3C65-4F0B-9B21-7E58C06D1F39}']
    /// <summary>Shows the picture, ENDOOM_WIDTH x ENDOOM_HEIGHT indexes of the palette</summary>
    procedure Present(const AScreen: TBytes);
    /// <summary>
    ///   OpenGL: the texture, ENDOOM_TEXTURE_WIDTH x ENDOOM_TEXTURE_HEIGHT pixels, after Present;
    ///   nil before it, after Release and in the software renderer
    /// </summary>
    function Pixels32: PLongWordArray;
    /// <summary>Frees the pictures</summary>
    procedure Release;
  end;

implementation

end.
