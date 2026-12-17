function rbc_save_figure(h, fileName)
    % Save in the current folder; change this if your LaTeX figure
    % directory is elsewhere.
    print(h, fileName, '-dpng', '-r300');
end
