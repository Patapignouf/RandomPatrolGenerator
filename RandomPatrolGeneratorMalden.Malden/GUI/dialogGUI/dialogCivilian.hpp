// ============================================================
//  DialogCivilian - compact civilian interrogation panel
//  Anchored at the bottom of the screen (centre stays free for doDialog)
//  Grid: 40 x 9.7 units
//  IDC: 10100 title | 10201-10203 actions | 10200 close
// ============================================================

// Top edge of the panel: bottom of the safe zone minus panel height minus margin
#define CIV_PANEL_Y (safezoneY + safezoneH - 10.7 * GUI_GRID_CENTER_H)

class DialogCivilian
{
    idd = 10000;
    movingEnable = 0;

    class ControlsBackground
    {
        // Main background
        class Background: RscText
        {
            idc = -1;
            x = GUI_GRID_CENTER_X;
            y = CIV_PANEL_Y;
            w = 40 * GUI_GRID_CENTER_W;
            h = 9.7 * GUI_GRID_CENTER_H;
            colorBackground[] = {0.09, 0.10, 0.11, 0.94};
        };

        // Title bar
        class HeaderBar: RscText
        {
            idc = -1;
            x = GUI_GRID_CENTER_X;
            y = CIV_PANEL_Y;
            w = 40 * GUI_GRID_CENTER_W;
            h = 2.5 * GUI_GRID_CENTER_H;
            colorBackground[] = {0.14, 0.17, 0.20, 1};
        };

        // Accent line under the title
        class HeaderAccent: RscText
        {
            idc = -1;
            x = GUI_GRID_CENTER_X;
            y = CIV_PANEL_Y + 2.5 * GUI_GRID_CENTER_H;
            w = 40 * GUI_GRID_CENTER_W;
            h = 0.15 * GUI_GRID_CENTER_H;
            colorBackground[] = {0.85, 0.65, 0.20, 1};
        };
    };

    class Controls
    {
        // Title: "You are talking to <name>"
        class Title: RscText
        {
            idc = 10100;
            text = "";
            x = GUI_GRID_CENTER_X + 1.5 * GUI_GRID_CENTER_W;
            y = CIV_PANEL_Y + 0.2 * GUI_GRID_CENTER_H;
            w = 27 * GUI_GRID_CENTER_W;
            h = 2.1 * GUI_GRID_CENTER_H;
            sizeEx = 1.1 * GUI_GRID_CENTER_H;
            colorText[] = {0.95, 0.95, 0.95, 1};
            colorBackground[] = {0, 0, 0, 0};
        };

        // Button: close (in the title bar)
        class CloseButton: RscButton
        {
            idc = 10200;
            text = "Close";
            x = GUI_GRID_CENTER_X + 30 * GUI_GRID_CENTER_W;
            y = CIV_PANEL_Y + 0.5 * GUI_GRID_CENTER_H;
            w = 8.5 * GUI_GRID_CENTER_W;
            h = 1.5 * GUI_GRID_CENTER_H;
            sizeEx = 0.9 * GUI_GRID_CENTER_H;
            colorText[] = {1, 1, 1, 1};
            colorBackground[] = {0.45, 0.15, 0.15, 1};
            colorBackgroundActive[] = {0.75, 0.22, 0.22, 1};
            colorFocused[] = {0.55, 0.18, 0.18, 1};
        };

        // Button: ask for a task
        class ButtonTask: RscButton
        {
            idc = 10201;
            text = "Ask for a task";
            tooltip = "Ask the civilian if they know of an objective";
            x = GUI_GRID_CENTER_X + 1.5 * GUI_GRID_CENTER_W;
            y = CIV_PANEL_Y + 3.3 * GUI_GRID_CENTER_H;
            w = 37 * GUI_GRID_CENTER_W;
            h = 1.6 * GUI_GRID_CENTER_H;
            sizeEx = 0.9 * GUI_GRID_CENTER_H;
            colorText[] = {1, 1, 1, 1};
            colorBackground[] = {0.20, 0.25, 0.30, 1};
            colorBackgroundActive[] = {0.85, 0.65, 0.20, 1};
            colorFocused[] = {0.28, 0.34, 0.40, 1};
        };

        // Button: ask for intel
        class ButtonIntel: ButtonTask
        {
            idc = 10202;
            text = "Ask for intel";
            tooltip = "Get information about the area";
            y = CIV_PANEL_Y + 5.3 * GUI_GRID_CENTER_H;
        };

        // Button: recruit
        class ButtonJoin: ButtonTask
        {
            idc = 10203;
            text = "Ask civilian to join your team";
            tooltip = "The civilian may accept or refuse";
            y = CIV_PANEL_Y + 7.3 * GUI_GRID_CENTER_H;
        };
    };
};
