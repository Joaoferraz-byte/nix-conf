{ monitorProfile ? "myMachine", ... }:

let
  monitorRules = {
    latitude = [
      {
        selector = "desc:BOE 0x07BB";
        scale = 1.25;
        position = "position at x=0 y=0";
      }
      {
        selector = "desc:Samsung Electric Company S24D332 0x59325956";
        scale = 1;
        position = "position at x=1536 y=0";
      }
    ];
    # No explicit output is declared for myMachine. niri discovers connected
    # outputs at runtime and therefore does not reserve a phantom second screen.
    myMachine = [ ];
  };

  rules = monitorRules.${monitorProfile} or [ ];
  renderRule = rule: ''
output "${rule.selector}" {
  scale ${toString rule.scale}
  ${rule.position}
}
'';
in
{
  home.file.".config/niri/outputs.kdl".text = builtins.concatStringsSep "\n" (map renderRule rules);
}
