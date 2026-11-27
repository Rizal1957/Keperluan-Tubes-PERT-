
clc;
clear;
close all;

fprintf('========================================\n');
fprintf('       PROGRAM PROJECT EVALUATION       \n');
fprintf('       AND REVIEW TECHNIQUE (PERT)      \n');
fprintf('========================================\n');

%% 1. DATA AKTIVITAS

nama = ["A";"B";"C";"D";"E";"F";"G";"H"; ...
        "I";"J";"K";"L";"M";"N";"O";"P"];

optimis = [12;12;11;11;12;10;12;7;7;24;30;10;36;9;20;30];

normal  = [14;14;13;13;14;13;13;8;9;26;35;12;38;11;26;33];

pesimis = [16;16;15;15;16;15;14;9;10;28;38;14;40;13;30;35];

pred = {
    {}
    {'A'}
    {'B'}
    {'C'}
    {'D'}
    {'E'}
    {'F'}
    {'G'}
    {'D'}
    {'D'}
    {'I','J'}
    {'K'}
    {'L'}
    {'M'}
    {'N'}
    {'O','H'}
};

n = length(nama);

%% 2. PERHITUNGAN WAKTU HARAPAN DAN VARIANS

te = (optimis + 4*normal + pesimis)/6;

varians = ((pesimis-optimis)/6).^2;

durasi = te;

%% 3. MEMBENTUK SUCCESSOR

succ = cell(n,1);

for i = 1:n

    for j = 1:length(pred{i})

        idx = find(nama == string(pred{i}{j}),1);

        if isempty(idx)
            error('Predecessor tidak ditemukan.');
        end

        succ{idx} = [succ{idx},i];

    end

end

%% 4. TOPOLOGICAL SORT

indegree = zeros(n,1);

for i = 1:n
    indegree(i) = length(pred{i});
end

queue = find(indegree == 0)';
urutan = [];

while ~isempty(queue)

    u = queue(1);
    queue(1) = [];

    urutan = [urutan,u];

    for v = succ{u}

        indegree(v) = indegree(v)-1;

        if indegree(v) == 0
            queue = [queue,v];
        end

    end

end

if length(urutan) ~= n
    error('Jaringan memiliki siklus atau hubungan tidak valid!');
end

%% 5. FORWARD PASS

ES = zeros(n,1);
EF = zeros(n,1);

for k = 1:n

    u = urutan(k);

    for j = 1:length(pred{u})

        idx = find(nama == string(pred{u}{j}),1);

        ES(u) = max(ES(u),EF(idx));

    end

    EF(u) = ES(u)+durasi(u);

end

%% 6. MENENTUKAN DURASI PROYEK

aktivitasAkhir = find(cellfun(@isempty,succ));

projectDuration = max(EF(aktivitasAkhir));

%% 7. BACKWARD PASS

LS = zeros(n,1);
LF = zeros(n,1);

for k = n:-1:1

    u = urutan(k);

    if isempty(succ{u})

        LF(u) = projectDuration;

    else

        LF(u) = min(LS(succ{u}));

    end

    LS(u) = LF(u)-durasi(u);

end

%% 8. TOTAL FLOAT DAN STATUS

TF = LS-ES;

status = strings(n,1);

for i = 1:n

    if abs(TF(i)) < 1e-9

        TF(i) = 0;
        status(i) = "Kritis";

    else

        status(i) = "Nonkritis";

    end

end

%% 9. MENAMPILKAN DATA AWAL PERT

DataAwal = table(nama,optimis,normal,pesimis);

fprintf('\n========================================\n');
fprintf('             DATA AWAL PERT\n');
fprintf('========================================\n');

disp(DataAwal);

%% 10. HASIL PERHITUNGAN PERT

HasilPERT = table(nama,te,varians);

fprintf('\n========================================\n');
fprintf('          HASIL PERHITUNGAN PERT\n');
fprintf('========================================\n');

disp(HasilPERT);

%% 11. TABEL HASIL ANALISIS PERT

HasilAnalisis = table( ...
    nama,ES,EF,LS,LF,TF,status);

fprintf('\n========================================\n');
fprintf('          HASIL ANALISIS PERT\n');
fprintf('========================================\n');

disp(HasilAnalisis);

fprintf('Durasi harapan proyek = %.2f hari\n', ...
    projectDuration);

%% 12. MENAMPILKAN AKTIVITAS KRITIS

fprintf('\n========================================\n');
fprintf('             AKTIVITAS KRITIS\n');
fprintf('========================================\n');

disp(nama(TF==0)');

%% 13. MENELUSURI SELURUH LINTASAN KRITIS

fprintf('\n========================================\n');
fprintf('              LINTASAN KRITIS\n');
fprintf('========================================\n');

jalur = {};

for i = 1:n

    if isempty(pred{i}) && TF(i)==0

        jalur = telusuriJalurKritis( ...
            i,string(nama(i)),succ, ...
            TF,ES,EF,nama,jalur,projectDuration);

    end

end

for i = 1:length(jalur)
    fprintf('%s\n',jalur{i});
end

fprintf('Jumlah lintasan kritis = %d\n',length(jalur));

%% 14. VARIANS DAN SIMPANGAN BAKU PROYEK

variansProyek = sum(varians(TF==0));

simpanganBaku = sqrt(variansProyek);

fprintf('\n========================================\n');
fprintf('         ANALISIS VARIANS PROYEK\n');
fprintf('========================================\n');

fprintf('Varians proyek       = %.4f\n',variansProyek);

fprintf('Simpangan baku       = %.4f hari\n',simpanganBaku);

%% 15. ANALISIS PROBABILITAS PENYELESAIAN

target = input('\nMasukkan target waktu proyek (hari): ');

if ~isscalar(target) || ~isfinite(target) || target < 0
    error('Target harus berupa bilangan nonnegatif.');
end

z = (target-projectDuration)/simpanganBaku;

probabilitas = 0.5*(1+erf(z/sqrt(2)));

probabilitasTerlambat = 1-probabilitas;

fprintf('\n========================================\n');
fprintf('        ANALISIS PROBABILITAS PERT\n');
fprintf('========================================\n');

fprintf('Waktu harapan proyek   = %.2f hari\n',projectDuration);

fprintf('Varians proyek         = %.4f\n',variansProyek);

fprintf('Simpangan baku         = %.4f hari\n',simpanganBaku);

fprintf('Target penyelesaian    = %.2f hari\n',target);

fprintf('Nilai Z                = %.4f\n',z);

fprintf('Probabilitas selesai   = %.2f%%\n', ...
    probabilitas*100);

fprintf('Probabilitas terlambat = %.2f%%\n', ...
    probabilitasTerlambat*100);

%% 16. DIAGRAM BALOK JADWAL PROYEK

figure('Name','Diagram Balok PERT', ...
       'NumberTitle','off', ...
       'Color','white');

hold on;

for i = 1:n

    y = n-i+1;

    if TF(i)==0

        warna = [0.85 0.10 0.10];

    else

        warna = [0.15 0.40 0.85];

    end

    % Balok durasi aktivitas

    rectangle('Position', ...
        [ES(i),y-0.3,durasi(i),0.6], ...
        'FaceColor',warna, ...
        'EdgeColor','black');

    % Nama aktivitas

    text(ES(i)+durasi(i)/2,y,char(nama(i)), ...
        'HorizontalAlignment','center', ...
        'VerticalAlignment','middle', ...
        'Color','white', ...
        'FontWeight','bold');

    % Balok Total Float

    if TF(i)>0

        rectangle('Position', ...
            [EF(i),y-0.3,TF(i),0.6], ...
            'FaceColor',[0.20 0.70 0.30], ...
            'EdgeColor','black');

    end

end

%% 17. PENGATURAN GRAFIK

yticks(1:n);

yticklabels(flip(nama));

xlabel('Waktu (Hari)');

ylabel('Aktivitas');

title('DIAGRAM BALOK JADWAL WAKTU PROYEK - PERT');

xlim([0 projectDuration+2]);

ylim([0 n+1]);

grid on;
box on;

set(gca,'YDir','normal');
set(gca,'FontSize',10);

% Legenda

h1 = patch(NaN,NaN,[0.85 0.10 0.10]);

h2 = patch(NaN,NaN,[0.15 0.40 0.85]);

h3 = patch(NaN,NaN,[0.20 0.70 0.30]);

legend([h1,h2,h3], ...
    {'Aktivitas Kritis', ...
     'Aktivitas Nonkritis', ...
     'Total Float'}, ...
     'Location','best');

hold off;

fprintf('\nDiagram balok PERT berhasil dibuat!\n');

%% FUNGSI UNTUK MENELUSURI LINTASAN KRITIS

function hasil = telusuriJalurKritis( ...
    u,path,succ,TF,ES,EF,nama,hasil,projectDuration)

    if isempty(succ{u})

        if abs(EF(u)-projectDuration)<1e-9
            hasil{end+1} = char(path);
        end

        return;

    end

    for v = succ{u}

        if TF(u)==0 && TF(v)==0 && ...
           abs(EF(u)-ES(v))<1e-9

            hasil = telusuriJalurKritis( ...
                v,path+" -> "+nama(v), ...
                succ,TF,ES,EF,nama,hasil,projectDuration);

        end

    end

end
