

    function multiselect
    fig = uifigure('Position',[100 100 350 275]);

    % Create Text Area
    txt = uitextarea(fig,...
    'Position',[125 80 100 50]);

    % Create List Box
    lbox = uilistbox(fig,...
        'Items', {'Freezing', 'Warm', 'Hot', 'Boiling'},...
        'ItemsData', [0, 25, 40, 100],...
        'Position',[125 150 150 75],...
        'Multiselect','on','ValueChangedFcn', @listbox1_Callback);

    function listbox1_Callback(hObject, eventdata, handles)
    index_selected = get(hObject,'Value');
    text.Value = get(hObject,'Items');
    
    end
    end
