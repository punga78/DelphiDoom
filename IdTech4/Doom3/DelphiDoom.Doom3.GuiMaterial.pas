{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - a material as a gui sees it           }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.GuiMaterial;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DelphiDoom.Gui.Material.Intf;

type
  /// <summary>
  ///   A material of the declarations as a gui of the program without a renderer sees it: its name only. No image
  ///   is loaded, so the size of the first image is 0 by 0 (idMaterial::GetImageWidth reads the uploaded image: the
  ///   guis of mars_city1 never ask it, they have no naturalmatscale, slider, list or edit window), there is no
  ///   cinematic (length 0: the movies of guis/movies do not play) and it is never defaulted (nothing tells a missing
  ///   image)
  /// </summary>
  TD3GuiMaterial = class(TInterfacedObject, IGuiMaterial)
  strict private
    FName: AnsiString;
  public
    /// <summary>The material of that name</summary>
    constructor Create(const AName: AnsiString);
    /// <summary>The name the material was found with</summary>
    function GetName: AnsiString;
    /// <summary>0: no image is loaded</summary>
    function GetImageWidth: Integer;
    /// <summary>0: no image is loaded</summary>
    function GetImageHeight: Integer;
    /// <summary>0: no cinematic plays</summary>
    function GetCinematicLength: Integer;
    /// <summary>Nothing: no cinematic plays</summary>
    procedure UpdateCinematic(const ATime: Integer);
    /// <summary>Nothing: no cinematic plays</summary>
    procedure ResetCinematicTime(const ATime: Integer);
    /// <summary>False: nothing tells a missing image</summary>
    function IsDefaulted: Boolean;
    /// <summary>Nothing: there is no sort to change without the backend</summary>
    procedure SetGuiSort;
  end;

implementation

{ TD3GuiMaterial }

constructor TD3GuiMaterial.Create(const AName: AnsiString);
begin
  inherited Create;
  FName := AName;
end;

function TD3GuiMaterial.GetName: AnsiString;
begin
  Result := FName;
end;

function TD3GuiMaterial.GetImageWidth: Integer;
begin
  Result := 0;
end;

function TD3GuiMaterial.GetImageHeight: Integer;
begin
  Result := 0;
end;

function TD3GuiMaterial.GetCinematicLength: Integer;
begin
  Result := 0;
end;

procedure TD3GuiMaterial.UpdateCinematic(const ATime: Integer);
begin
end;

procedure TD3GuiMaterial.ResetCinematicTime(const ATime: Integer);
begin
end;

function TD3GuiMaterial.IsDefaulted: Boolean;
begin
  Result := False;
end;

procedure TD3GuiMaterial.SetGuiSort;
begin
end;

end.
