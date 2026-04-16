
%Img_to_coordinates_256x256

img = imread("C:\Niyati\college\FPGA\Journal\Image_Extraction\cameraman.tif");
img = imresize(img,[256 256]);
%img = rgb2gray(img);
imshow(img,[])
data=[];
for x = 1:256
    for y = 1:256
        pixel=img(x,y);
        data=[data;x,y,pixel];
        fprintf('%d, %d, %d\n', x, y, pixel);
    end
end
