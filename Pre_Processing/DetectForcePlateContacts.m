function ContactData = DetectForcePlateContacts(Fz, Time)

StartThreshold = 20;
EndThreshold = 15;

Fz = Fz(:);
Time = Time(:);

Contact = false(size(Fz));
IsInContact = false;

for i = 1:numel(Fz)
    if ~IsInContact && Fz(i) >= StartThreshold
        IsInContact = true;
    elseif IsInContact && Fz(i) <= EndThreshold
            IsInContact = false;   
    end
    Contact(i) = IsInContact;
end

Transitions = diff([false;Contact;false]);

StartIndices = find(Transitions == 1);
EndIndices = find(Transitions == -1) - 1;

Intervals = table(...
    StartIndices, ...
    EndIndices, ...
    Time(StartIndices), ...
    Time(EndIndices), ...
    'VariableNames', ...
    {'StartIndex', 'EndIndex', 'StartTime', 'EndTime'});

    ContactData.Contact = Contact;
    ContactData.Intervals = Intervals;
    ContactData.NumberOfContacts = height(Intervals);
    ContactData.StartThreshold = StartThreshold;
    ContactData.EndThreshold = EndThreshold;
end
