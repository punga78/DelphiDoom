{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the skins of the materials (contract)     }
{                                                                              }
{  What the frontend asks of an idDeclSkin: the material a skin puts in place  }
{  of another. Written for the repository.                                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.Skins.Intf;

{$I DelphiDoom.D3Render.inc}

interface

type
  /// <summary>
  ///   The skins of the materials of a world (get it with <c>Supports(Materials, ID3RenderSkins, Skins)</c>; a set
  ///   of materials without it has no skins: every surface keeps its material)
  /// </summary>
  ID3RenderSkins = interface
    ['{5C0E8B7A-2D41-4E93-A6F8-91B3C7D20E54}']
    /// <summary>
    ///   idDeclSkin::RemapShaderBySkin: the name of the material the skin gives for this one (the same name when the
    ///   skin has no mapping for it or is not declared; '' when it maps it to nothing)
    /// </summary>
    function RemapShaderBySkin(const AMaterialName, ASkinName: AnsiString): AnsiString;
  end;

implementation

end.
