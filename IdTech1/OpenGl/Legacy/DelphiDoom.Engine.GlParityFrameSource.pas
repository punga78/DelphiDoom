{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the frame for the parity tools in the OpenGL build     }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.GlParityFrameSource;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Engine.Parity.FrameSource.Intf,
  DelphiDoom.Parity.Types;

type
  /// <summary>
  ///   IEngineParityFrameSource of the OpenGL executables, which have no frame to hash or to dump: the calls to
  ///   OpenGL are recorded by Framework\Sistema\OpenGlBinding\Recorder
  /// </summary>
  TEngineGlParityFrameSource = class(TInterfacedObject, IEngineParityFrameSource)
  public
    /// <summary>Always False, with everything set to zero</summary>
    function Capture(out APixels: Pointer; out ABytesPerPixel: Integer; out ALayout: TParityFrameLayout;
      out APaletteHash: UInt64): Boolean;
    /// <summary>Always raises EParityException</summary>
    function ReadRgb(out AWidth, AHeight: Integer): Pointer;
  end;

implementation

const
  SNoSoftwareFrame = 'The frame hash and the frame dump are for the software renderer; use the OpenGL recorder';

{ TEngineGlParityFrameSource }

function TEngineGlParityFrameSource.Capture(out APixels: Pointer; out ABytesPerPixel: Integer;
  out ALayout: TParityFrameLayout; out APaletteHash: UInt64): Boolean;
begin
  APixels := nil;
  ABytesPerPixel := 0;
  ALayout := Default(TParityFrameLayout);
  APaletteHash := 0;
  Result := False;
end;

function TEngineGlParityFrameSource.ReadRgb(out AWidth, AHeight: Integer): Pointer;
begin
  raise EParityException.Create(SNoSoftwareFrame);
end;

end.
