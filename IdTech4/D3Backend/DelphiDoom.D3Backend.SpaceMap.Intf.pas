{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the spaces of a view by entity (contract)      }
{                                                                              }
{  Which viewEntity_t a surface of the frontend is drawn in. Written for the   }
{  repository.                                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.SpaceMap.Intf;

{$I DelphiDoom.D3Backend.inc}

interface

type
  /// <summary>The space of a view (TD3BackendView.Spaces) of an entity of the frontend</summary>
  ID3BackendSpaceMap = interface
    ['{C93E15B7-4A20-4D6F-8B31-E7A05F92C6D4}']
    /// <summary>
    ///   The index of the space of the entity in the view; D3_WORLD_SPACE gives the world space of the view
    ///   (tr.viewDef->worldSpace, the space of the prelight shadows). ED3BackendException for an entity that is not
    ///   in the view
    /// </summary>
    function SpaceOf(const AEntityHandle: Integer): Integer;
  end;

implementation

end.
