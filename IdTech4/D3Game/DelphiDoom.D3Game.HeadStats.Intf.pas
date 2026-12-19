{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the counts of the heads of the actors     }
{                                                                              }
{  Written for the repository.                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.HeadStats.Intf;

{$I DelphiDoom.D3Game.inc}

interface

type
  /// <summary>
  ///   The heads of the actors (idAFAttachment of idActor::SetupHead) in the last frame and the damage they passed to
  ///   their body; the damage counts (ID3DamageStats) are given by the same object
  /// </summary>
  ID3HeadStats = interface
    ['{4C2B7A16-9E3D-4F08-B6A1-73D5E20C9F41}']
    /// <summary>
    ///   The heads of the frame: those of a shown actor, those presented, those with the combat model linked
    /// </summary>
    procedure NoteFrame(const AHeads, APresented, ALinked: Integer);
    /// <summary>idAFAttachment::Damage passed a damage to the body, at the joint of the part</summary>
    procedure NoteAttachmentDamage;
    /// <summary>The heads of shown actors in the last frame</summary>
    function GetHeads: Integer;
    /// <summary>The heads with an entity definition in the last frame</summary>
    function GetPresented: Integer;
    /// <summary>The heads whose combat model was linked in the last frame</summary>
    function GetLinked: Integer;
    /// <summary>The damages a part passed to its body</summary>
    function GetAttachmentDamages: Integer;
  end;

implementation

end.
