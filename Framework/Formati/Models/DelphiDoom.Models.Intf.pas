{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - the contracts                               }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.Intf;

{$I DelphiDoom.Models.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Models.Types;

type
  /// <summary>
  ///   Where a procedural model is drawn: a call for each command of the model. The renderer
  ///   gives the real calls (OpenGL), a test gives a recorder.
  /// </summary>
  IModelRenderer = interface
    /// <summary>Opens a primitive; the vertexes that follow belong to it until EndPrimitive.</summary>
    /// <param name="AMode">GL primitive number (4 triangles, 5 strip, 6 fan, 7 quads, 9 polygon).</param>
    ['{5D8E2A41-B3F6-4C07-9A15-E0C7D4B28F93}']
    procedure BeginPrimitive(const AMode: Integer);
    /// <summary>Closes the open primitive; an implementation may turn its vertexes into triangles now.</summary>
    procedure EndPrimitive;
    /// <summary>Sets the texture point of the vertexes that follow.</summary>
    procedure TexCoord2f(const AU, AV: Single);
    /// <summary>Adds a vertex in the current matrix space, in the axis order of the renderer.</summary>
    procedure Vertex3f(const AX, AY, AZ: Single);
    /// <summary>Sets an opaque color, components 0..1.</summary>
    procedure Color3f(const AR, AG, AB: Single);
    /// <summary>Sets a color with alpha, components 0..1.</summary>
    procedure Color4f(const AR, AG, AB, AA: Single);
    /// <summary>Sets the normal of the vertexes that follow; an implementation may ignore it.</summary>
    procedure Normal3f(const ANX, ANY, ANZ: Single);
    /// <summary>Chooses which matrix the next matrix calls change (GL matrix mode number).</summary>
    procedure MatrixMode(const AMode: Integer);
    /// <summary>Saves the current matrix on the stack.</summary>
    procedure PushMatrix;
    /// <summary>Restores the matrix saved by the last PushMatrix.</summary>
    procedure PopMatrix;
    /// <summary>Moves the following geometry by the given distance on each axis.</summary>
    procedure Translatef(const AX, AY, AZ: Single);
    /// <summary>Rotates the following geometry around an axis.</summary>
    /// <param name="AAngle">Angle in degrees.</param>
    /// <param name="AX">Axis x.</param>
    /// <param name="AY">Axis y.</param>
    /// <param name="AZ">Axis z.</param>
    procedure Rotatef(const AAngle, AX, AY, AZ: Single);
    /// <summary>Resets the current matrix to the identity.</summary>
    procedure LoadIdentity;
    /// <summary>Scales the following geometry on each axis.</summary>
    procedure Scalef(const AX, AY, AZ: Single);
  end;

implementation

end.
