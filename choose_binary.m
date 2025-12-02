function [answer] = choose_binary(Title,Label1,Label2)
% returns either 1 for Label1 or a 0 for Label2

fig = uifigure('Position',[500 500 325 150],'Name','Select your choice');
fig.Visible = 'on';
uilabel(fig, 'Text', Title, 'Position', [25 110 260 30]);

    % create two push buttons
    button1 = uibutton(fig, 'push', 'Text', Label1, 'Position', [20 30 100 40]);
    button2 = uibutton(fig, 'push', 'Text', Label2, 'Position', [160 30 100 40]);

    % set up a callback function for each button that closes the figure and
    % returns either the value 1 or 0 depending which of the button pressed
    button1.ButtonPushedFcn = @(~, ~) buttonCallback(1);
    button2.ButtonPushedFcn = @(~, ~) buttonCallback(0);

    % wait for the figure to be closed by the user
    waitfor(fig);

    % define the callback function that returns the button label
    function buttonCallback(value)
        answer = value;
        delete(fig);
    end
end
% end