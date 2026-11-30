function ft = flag_conventions(org, dtype)

switch org
    case 'woce'
        switch dtype
            case 'niskin'
                ft = {'1 no info';
                    '2 no problems noted';
                    '3 leaking';
                    '4 did not trip correctly';
                    '5 not reported';
                    '7 unknown problem';
                    '9 samples not drawn'};
            case 'ctd'
                ft = {'1 = not calibrated';
                    '2 = acceptable';
                    '3 = questionable';
                    '4 = bad';
                    '5 = not reported';
                    '6 = interpolated over a pressure interval larger than 2 dbar';
                    '7 = despiked';
                    '9 = not sampled'};

            case 'samp'
                ft = {'1 = sample drawn but analysis not received';
                    '2 = acceptable';
                    '3 = questionable';
                    '4 = bad';
                    '5 = not reported';
                    '6 = mean of duplicates';
                    '9 = sample not drawn'};
        end
end
