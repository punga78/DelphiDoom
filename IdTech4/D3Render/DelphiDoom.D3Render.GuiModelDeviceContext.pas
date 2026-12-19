{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the renderer seen by a gui                }
{                                                                              }
{  Port of idRenderSystemLocal::SetColor and DrawStretchPic (RenderSystem.cpp)  }
{  of the Doom 3 GPL Source Code: the calls of idDeviceContext forwarded to    }
{  the gui model. Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media     }
{  company.                                                                    }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.GuiModelDeviceContext;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec4, DelphiDoom.Gui.Types, DelphiDoom.Gui.Material.Intf, DelphiDoom.Gui.DeviceContext.Intf,
  DelphiDoom.D3Render.GuiModel;

type
  /// <summary>
  ///   The surface of the device context of the guis of Doom 3 (<c>renderSystem</c> as idDeviceContext calls it):
  ///   SetColor and DrawStretchPic go to the gui model (tr.guiModel), the quad with the indexes 3 0 2 2 0 1 of
  ///   idDeviceContext and the clip rectangle of the defaults of RenderSystem.h (0, 0, 640, 480). The calls of the
  ///   menus of Quake III raise ED3RenderException: a gui of Doom 3 never makes them. The model is not owned
  /// </summary>
  TD3GuiModelDeviceContext = class(TInterfacedObject, IGuiDeviceContext)
  strict private
    FModel: TD3GuiModel;
    FDrawCalls: Integer;
  public
    /// <summary>EArgumentNilException when the model is nil</summary>
    constructor Create(const AModel: TD3GuiModel);
    /// <summary>Quake III: raises ED3RenderException</summary>
    procedure SetColor(const AColor: TGuiColor); overload;
    /// <summary>Quake III: raises ED3RenderException</summary>
    procedure DrawHandlePic(const ARect: TGuiRect; const AAsset: Integer);
    /// <summary>Quake III: raises ED3RenderException</summary>
    procedure FillRect(const ARect: TGuiRect; const AColor: TGuiColor);
    /// <summary>Quake III: raises ED3RenderException</summary>
    procedure DrawRect(const ARect: TGuiRect; const ASize: Single; const AColor: TGuiColor);
    /// <summary>Quake III: raises ED3RenderException</summary>
    procedure DrawText(const AX, AY, AScale: Single; const AColor: TGuiColor; const AText: AnsiString;
      const AAdjust: Single; const ALimit, AStyle: Integer);
    /// <summary>Quake III: raises ED3RenderException</summary>
    function TextWidth(const AText: AnsiString; const AScale: Single; const ALimit: Integer): Integer;
    /// <summary>Quake III: raises ED3RenderException</summary>
    function TextHeight(const AText: AnsiString; const AScale: Single; const ALimit: Integer): Integer;
    /// <summary>renderSystem->SetColor: guiModel->SetColor</summary>
    procedure SetColor(const AColor: TIdVec4); overload;
    /// <summary>
    ///   renderSystem->DrawStretchPic( verts, indexes, 4, 6, shader, clip ): guiModel->DrawStretchPic with the
    ///   clip rectangle 0, 0, 640, 480; the transformed quads of idDeviceContext are the clipped ones
    /// </summary>
    procedure DrawStretchPic(const AQuad: TGuiQuad; const AMaterial: IGuiMaterial; const ATransformed: Boolean);
    /// <summary>The DrawStretchPic calls so far (every quad a gui drew, also those clipped away)</summary>
    property DrawCalls: Integer read FDrawCalls;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Models.Static.Types, DelphiDoom.D3Render.Types, DelphiDoom.D3Render.GuiModel.Types;

const
  SNotQuake3 = 'The renderer of the guis of Doom 3 has no %s (a call of the menus of Quake III)';
  // the indexes idDeviceContext::DrawStretchPic and DrawStretchPicRotated give with their four vertexes
  QUAD_INDEXES: array[0..5] of Integer = (3, 0, 2, 2, 0, 1);

{ TD3GuiModelDeviceContext }

constructor TD3GuiModelDeviceContext.Create(const AModel: TD3GuiModel);
begin
  inherited Create;
  if not Assigned(AModel) then
    raise EArgumentNilException.Create('AModel');
  FModel := AModel;
end;

procedure TD3GuiModelDeviceContext.SetColor(const AColor: TGuiColor);
begin
  raise ED3RenderException.CreateFmt(SNotQuake3, ['SetColor of a menu color']);
end;

procedure TD3GuiModelDeviceContext.DrawHandlePic(const ARect: TGuiRect; const AAsset: Integer);
begin
  raise ED3RenderException.CreateFmt(SNotQuake3, ['DrawHandlePic']);
end;

procedure TD3GuiModelDeviceContext.FillRect(const ARect: TGuiRect; const AColor: TGuiColor);
begin
  raise ED3RenderException.CreateFmt(SNotQuake3, ['FillRect']);
end;

procedure TD3GuiModelDeviceContext.DrawRect(const ARect: TGuiRect; const ASize: Single; const AColor: TGuiColor);
begin
  raise ED3RenderException.CreateFmt(SNotQuake3, ['DrawRect']);
end;

procedure TD3GuiModelDeviceContext.DrawText(const AX, AY, AScale: Single; const AColor: TGuiColor;
  const AText: AnsiString; const AAdjust: Single; const ALimit, AStyle: Integer);
begin
  raise ED3RenderException.CreateFmt(SNotQuake3, ['DrawText']);
end;

function TD3GuiModelDeviceContext.TextWidth(const AText: AnsiString; const AScale: Single;
  const ALimit: Integer): Integer;
begin
  raise ED3RenderException.CreateFmt(SNotQuake3, ['TextWidth']);
end;

function TD3GuiModelDeviceContext.TextHeight(const AText: AnsiString; const AScale: Single;
  const ALimit: Integer): Integer;
begin
  raise ED3RenderException.CreateFmt(SNotQuake3, ['TextHeight']);
end;

procedure TD3GuiModelDeviceContext.SetColor(const AColor: TIdVec4);
begin
  FModel.SetColor(AColor.X, AColor.Y, AColor.Z, AColor.W);
end;

procedure TD3GuiModelDeviceContext.DrawStretchPic(const AQuad: TGuiQuad; const AMaterial: IGuiMaterial;
  const ATransformed: Boolean);
var
  LVerts: array[0..3] of TStaticDrawVert;
  LIndex: Integer;
begin
  Inc(FDrawCalls);
  for LIndex := 0 to 3 do
  begin
    LVerts[LIndex].Clear;
    LVerts[LIndex].Xyz.X := AQuad[LIndex].Xyz.X;
    LVerts[LIndex].Xyz.Y := AQuad[LIndex].Xyz.Y;
    LVerts[LIndex].Xyz.Z := AQuad[LIndex].Xyz.Z;
    LVerts[LIndex].St.X := AQuad[LIndex].S;
    LVerts[LIndex].St.Y := AQuad[LIndex].T;
    LVerts[LIndex].Normal.SetValues(0, 0, 1);
    LVerts[LIndex].Tangents[0].SetValues(1, 0, 0);
    LVerts[LIndex].Tangents[1].SetValues(0, 1, 0);
  end;
  FModel.DrawStretchPic(LVerts, QUAD_INDEXES, AMaterial, ATransformed, 0, 0, D3_GUI_SCREEN_WIDTH,
    D3_GUI_SCREEN_HEIGHT);
end;

end.
