{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the draw of the triangles of a surface         }
{                                                                              }
{  Port of RB_DrawElementsWithCounters (tr_render.cpp) of the Doom 3 GPL       }
{  Source Code, without index buffers. Copyright (C) 1999-2011 id Software     }
{  LLC, a ZeniMax Media company. This unit is derived from the Doom 3 GPL      }
{  source code and is therefore available under the GNU General Public         }
{  License, version 3 or (at your option) any later version, with the         }
{  additional terms of the Doom 3 Source Code License                          }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and             }
{  trademarks, no use of the licensors' names for publicity, warranty          }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.ElementsDrawer;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.D3Backend.GlDevice.Intf,
  DelphiDoom.D3Backend.DrawSettings.Intf,
  DelphiDoom.D3Backend.View.Types;

type
  /// <summary>
  ///   glDrawElements of the indexes of a surface from client memory (r_useIndexBuffers 0, the default: the index
  ///   cache is never used). The counters of backEnd.pc are not kept
  /// </summary>
  TD3ElementsDrawer = class sealed
  strict private
    FDevice: ID3GlDevice;
    FSettings: ID3BackendDrawSettings;
  public
    /// <summary>EArgumentNilException if a dependency is nil</summary>
    constructor Create(const ADevice: ID3GlDevice; const ASettings: ID3BackendDrawSettings);
    /// <summary>
    ///   RB_DrawElementsWithCounters: GL_TRIANGLES of every index (3 with r_singleTriangle), GL_UNSIGNED_INT. The
    ///   vertex arrays must be set; nothing for no index
    /// </summary>
    procedure Draw(const ATriangles: TD3BackendTriangles);
  end;

implementation

uses
  System.SysUtils,
  dglOpenGL;

resourcestring
  SElementsDeviceNil = 'The draw of the elements needs a device';
  SElementsSettingsNil = 'The draw of the elements needs the settings of the drawing';

{ TD3ElementsDrawer }

constructor TD3ElementsDrawer.Create(const ADevice: ID3GlDevice; const ASettings: ID3BackendDrawSettings);
begin
  inherited Create;
  if not Assigned(ADevice) then
    raise EArgumentNilException.Create(SElementsDeviceNil);
  if not Assigned(ASettings) then
    raise EArgumentNilException.Create(SElementsSettingsNil);
  FDevice := ADevice;
  FSettings := ASettings;
end;

procedure TD3ElementsDrawer.Draw(const ATriangles: TD3BackendTriangles);
var
  LCount: Integer;
begin
  if FSettings.SingleTriangle then
    LCount := 3
  else
    LCount := Length(ATriangles.Indexes);
  // glIndex_t is int: GL_INDEX_TYPE is GL_UNSIGNED_INT. The chains of the fog and blend lights draw a lit surface
  // without indexes too (the original does not test numIndexes there): glDrawElements with no index array, as the
  // NULL tri->indexes of the original (2026-12-20, slice 6: before it was not drawn)
  if Length(ATriangles.Indexes) = 0 then
    FDevice.DrawElements(GL_TRIANGLES, LCount, GL_UNSIGNED_INT, nil)
  else
    FDevice.DrawElements(GL_TRIANGLES, LCount, GL_UNSIGNED_INT, @ATriangles.Indexes[0]);
end;

end.
