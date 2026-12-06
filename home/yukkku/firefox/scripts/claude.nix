{ writeText, ... }: {
  matches = [ "https://claude.ai/*" ];
  css = writeText "custom.css" ''
    * {
      --cds-surface-1: transparent !important;
      --cds-surface-sidebar: rgba(0 0 0 / 0.5) !important;
      --cds-surface-popover: rgba(0 0 0 / 0.5) !important;
    }
    #frame-peek-popover {
      background-color: transparent !important;
    }
  '';
}
